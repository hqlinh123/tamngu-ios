import { createHmac } from 'crypto';

/** Đơn thanh toán gửi sang cổng */
export interface GatewayOrder {
  orderRef: string;
  amount: number; // VND
  info: string;
  returnUrl: string;
  ipnUrl: string;
  ip: string;
  now?: Date;
}

export type Method = 'momo' | 'zalopay' | 'vnpay' | 'card';

const hmac = (algo: 'sha256' | 'sha512', key: string, data: string) => createHmac(algo, key).update(data, 'utf8').digest('hex');

/** yyyyMMddHHmmss theo giờ Việt Nam */
function vnStamp(d: Date) {
  return new Date(d.getTime() + 7 * 3600_000).toISOString().replace(/[-:T]/g, '').slice(0, 14);
}

// MARK: - VNPay (cổng VNPAY, phiên bản 2.1.0)

export interface VnpayConfig { tmnCode: string; secret: string; url: string }

/** Mã hoá giống thư viện mẫu của VNPay: encodeURIComponent, khoảng trắng thành '+' */
const vnEncode = (v: string) => encodeURIComponent(v).replace(/%20/g, '+');

export function vnpaySignData(params: Record<string, string>) {
  return Object.keys(params).sort().map((k) => `${vnEncode(k)}=${vnEncode(params[k])}`).join('&');
}

export function vnpayPayUrl(cfg: VnpayConfig, o: GatewayOrder, bankCode?: string) {
  const now = o.now ?? new Date();
  const params: Record<string, string> = {
    vnp_Version: '2.1.0', vnp_Command: 'pay', vnp_TmnCode: cfg.tmnCode, vnp_Amount: String(o.amount * 100), vnp_CurrCode: 'VND',
    vnp_TxnRef: o.orderRef, vnp_OrderInfo: o.info, vnp_OrderType: 'other', vnp_Locale: 'vn', vnp_ReturnUrl: o.returnUrl,
    vnp_IpAddr: o.ip, vnp_CreateDate: vnStamp(now), vnp_ExpireDate: vnStamp(new Date(now.getTime() + 15 * 60_000)),
    ...(bankCode ? { vnp_BankCode: bankCode } : {}),
  };
  const data = vnpaySignData(params);
  return `${cfg.url}?${data}&vnp_SecureHash=${hmac('sha512', cfg.secret, data)}`;
}

/** Kiểm tra chữ ký tham số VNPay gửi về (IPN / return) */
export function vnpayVerify(cfg: VnpayConfig, query: Record<string, unknown>) {
  const params: Record<string, string> = {};
  for (const [k, v] of Object.entries(query)) {
    if (k.startsWith('vnp_') && k !== 'vnp_SecureHash' && k !== 'vnp_SecureHashType' && typeof v === 'string') params[k] = v;
  }
  const given = String(query.vnp_SecureHash ?? '').toLowerCase();
  return given.length > 0 && hmac('sha512', cfg.secret, vnpaySignData(params)) === given;
}

// MARK: - MoMo (API v2, captureWallet)

export interface MomoConfig { partnerCode: string; accessKey: string; secretKey: string; endpoint: string }

export function momoCreateSignature(cfg: MomoConfig, b: { amount: number; extraData: string; ipnUrl: string; orderId: string; orderInfo: string; redirectUrl: string; requestId: string; requestType: string }) {
  const raw = `accessKey=${cfg.accessKey}&amount=${b.amount}&extraData=${b.extraData}&ipnUrl=${b.ipnUrl}&orderId=${b.orderId}&orderInfo=${b.orderInfo}` +
    `&partnerCode=${cfg.partnerCode}&redirectUrl=${b.redirectUrl}&requestId=${b.requestId}&requestType=${b.requestType}`;
  return hmac('sha256', cfg.secretKey, raw);
}

export interface MomoIpn {
  partnerCode: string; orderId: string; requestId: string; amount: number; orderInfo: string; orderType: string;
  transId: number | string; resultCode: number; message: string; payType: string; responseTime: number | string; extraData: string; signature: string;
}

export function momoVerifyIpn(cfg: MomoConfig, b: MomoIpn) {
  const raw = `accessKey=${cfg.accessKey}&amount=${b.amount}&extraData=${b.extraData}&message=${b.message}&orderId=${b.orderId}&orderInfo=${b.orderInfo}` +
    `&orderType=${b.orderType}&partnerCode=${b.partnerCode}&payType=${b.payType}&requestId=${b.requestId}&responseTime=${b.responseTime}` +
    `&resultCode=${b.resultCode}&transId=${b.transId}`;
  return typeof b.signature === 'string' && hmac('sha256', cfg.secretKey, raw) === b.signature;
}

export async function momoCreate(cfg: MomoConfig, o: GatewayOrder): Promise<string> {
  const body = {
    partnerCode: cfg.partnerCode, requestId: o.orderRef, amount: o.amount, orderId: o.orderRef, orderInfo: o.info,
    redirectUrl: o.returnUrl, ipnUrl: o.ipnUrl, requestType: 'captureWallet', extraData: '', lang: 'vi',
  };
  const signature = momoCreateSignature(cfg, body);
  const res = await fetch(`${cfg.endpoint}/v2/gateway/api/create`, {
    method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ ...body, signature }),
    signal: AbortSignal.timeout(15_000),
  });
  const json = (await res.json().catch(() => ({}))) as { resultCode?: number; payUrl?: string; deeplink?: string; message?: string };
  if (json.resultCode !== 0 || !(json.deeplink || json.payUrl)) throw new Error(`MoMo: ${json.message ?? res.status}`);
  return json.deeplink ?? json.payUrl!;
}

// MARK: - ZaloPay (API v2)

export interface ZaloConfig { appId: string; key1: string; key2: string; endpoint: string }

export function zaloAppTransId(orderRef: string, now = new Date()) {
  return `${vnStamp(now).slice(2, 8)}_${orderRef}`;
}

export function zaloCreateMac(cfg: ZaloConfig, b: { app_trans_id: string; app_user: string; amount: number; app_time: number; embed_data: string; item: string }) {
  return hmac('sha256', cfg.key1, `${cfg.appId}|${b.app_trans_id}|${b.app_user}|${b.amount}|${b.app_time}|${b.embed_data}|${b.item}`);
}

export function zaloVerifyCallback(cfg: ZaloConfig, data: string, mac: string) {
  return typeof data === 'string' && typeof mac === 'string' && hmac('sha256', cfg.key2, data) === mac;
}

export async function zaloCreate(cfg: ZaloConfig, o: GatewayOrder): Promise<string> {
  const now = o.now ?? new Date();
  const b = {
    app_trans_id: zaloAppTransId(o.orderRef, now), app_user: 'tamngu', amount: o.amount, app_time: now.getTime(),
    embed_data: JSON.stringify({ redirecturl: o.returnUrl }), item: '[]',
  };
  const res = await fetch(`${cfg.endpoint}/v2/create`, {
    method: 'POST', headers: { 'Content-Type': 'application/json' }, signal: AbortSignal.timeout(15_000),
    body: JSON.stringify({ app_id: Number(cfg.appId), ...b, description: o.info, bank_code: '', callback_url: o.ipnUrl, mac: zaloCreateMac(cfg, b) }),
  });
  const json = (await res.json().catch(() => ({}))) as { return_code?: number; order_url?: string; return_message?: string };
  if (json.return_code !== 1 || !json.order_url) throw new Error(`ZaloPay: ${json.return_message ?? res.status}`);
  return json.order_url;
}

// MARK: - Cấu hình từ biến môi trường

export function gatewayConfig() {
  const e = process.env;
  return {
    vnpay: e.VNPAY_TMN_CODE && e.VNPAY_SECRET ? { tmnCode: e.VNPAY_TMN_CODE, secret: e.VNPAY_SECRET, url: e.VNPAY_URL ?? 'https://sandbox.vnpayment.vn/paymentv2/vpcpay.html' } : undefined,
    momo: e.MOMO_PARTNER_CODE && e.MOMO_ACCESS_KEY && e.MOMO_SECRET_KEY
      ? { partnerCode: e.MOMO_PARTNER_CODE, accessKey: e.MOMO_ACCESS_KEY, secretKey: e.MOMO_SECRET_KEY, endpoint: e.MOMO_ENDPOINT ?? 'https://test-payment.momo.vn' } : undefined,
    zalopay: e.ZALOPAY_APP_ID && e.ZALOPAY_KEY1 && e.ZALOPAY_KEY2
      ? { appId: e.ZALOPAY_APP_ID, key1: e.ZALOPAY_KEY1, key2: e.ZALOPAY_KEY2, endpoint: e.ZALOPAY_ENDPOINT ?? 'https://sb-openapi.zalopay.vn' } : undefined,
    /** Chế độ thử: không gọi cổng thật, đơn được coi như đã thanh toán. Không bao giờ bật khi production. */
    sandbox: e.PAYMENT_SANDBOX === '1' && e.NODE_ENV !== 'production',
  };
}
