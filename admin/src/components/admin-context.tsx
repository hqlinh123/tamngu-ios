'use client';
import { createContext, ReactNode, useContext } from 'react';
import type { Admin } from '@/lib/types';

const Ctx = createContext<Admin | null>(null);
export const AdminProvider = ({ admin, children }: { admin: Admin | null; children: ReactNode }) => <Ctx.Provider value={admin}>{children}</Ctx.Provider>;
export const useAdmin = () => useContext(Ctx);
/** Tài khoản chỉ xem không thấy các nút sửa */
export const useCanEdit = () => { const a = useContext(Ctx); return !!a && a.role !== 'VIEWER'; };
