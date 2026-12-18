import { Type } from 'class-transformer';
import {
  ArrayMaxSize, IsArray, IsBoolean, IsEnum, IsIn, IsOptional, IsString, Matches, MaxLength, MinLength, ValidateNested,
} from 'class-validator';
import { ContentStatus, Language } from '@prisma/client';
import { PageQuery } from '../common/pagination';

export class SentenceDto {
  @IsEnum(Language) language: Language;
  @IsString() @MinLength(1) text: string;
  @IsOptional() @IsString() reading?: string;
  @IsString() @MinLength(1) vietnamese: string;
  /** Các mảnh để làm bài sắp xếp câu; bỏ trống thì tự tách theo dấu cách (tiếng Anh) */
  @IsOptional() @IsArray() @ArrayMaxSize(30) @IsString({ each: true }) tokens?: string[];
}

export class WordFields {
  @IsString() @MinLength(1) @MaxLength(120) vietnamese: string;
  @IsString() @MinLength(1) @MaxLength(120) english: string;
  @IsOptional() @IsString() ipa?: string;
  @IsString() @MinLength(1) @MaxLength(60) japanese: string;
  @IsOptional() @IsString() kana?: string;
  @IsOptional() @IsString() romaji?: string;
  @IsString() @MinLength(1) @MaxLength(60) chinese: string;
  @IsOptional() @IsString() pinyin?: string;
  @IsOptional() @IsString() hanViet?: string;
  @IsOptional() @IsString() partOfSpeech?: string;
  @IsOptional() @IsIn(['A1', 'A2', 'B1', 'B2', 'C1', 'C2']) level?: string;
  @IsOptional() @IsEnum(ContentStatus) status?: ContentStatus;
  @IsOptional() @IsString() unitId?: string | null;
  @IsOptional() @IsArray() @ValidateNested({ each: true }) @Type(() => SentenceDto) sentences?: SentenceDto[];
}

export class CreateWordDto extends WordFields {
  /** Mã từ dạng slug (chữ thường, số, gạch ngang); bỏ trống thì tạo từ nghĩa tiếng Anh */
  @IsOptional() @Matches(/^[a-z0-9-]{1,60}$/, { message: 'Mã từ chỉ gồm chữ thường, số và dấu gạch ngang' }) id?: string;
}

export class UpdateWordDto {
  @IsOptional() @IsString() @MinLength(1) vietnamese?: string;
  @IsOptional() @IsString() @MinLength(1) english?: string;
  @IsOptional() @IsString() ipa?: string;
  @IsOptional() @IsString() @MinLength(1) japanese?: string;
  @IsOptional() @IsString() kana?: string;
  @IsOptional() @IsString() romaji?: string;
  @IsOptional() @IsString() @MinLength(1) chinese?: string;
  @IsOptional() @IsString() pinyin?: string;
  @IsOptional() @IsString() hanViet?: string;
  @IsOptional() @IsString() partOfSpeech?: string;
  @IsOptional() @IsIn(['A1', 'A2', 'B1', 'B2', 'C1', 'C2']) level?: string;
  @IsOptional() @IsEnum(ContentStatus) status?: ContentStatus;
  @IsOptional() @IsString() unitId?: string | null;
  @IsOptional() @IsArray() @ValidateNested({ each: true }) @Type(() => SentenceDto) sentences?: SentenceDto[];
}

export class WordQuery extends PageQuery {
  @IsOptional() @IsString() unitId?: string;
  @IsOptional() @IsString() level?: string;
  @IsOptional() @IsEnum(ContentStatus) status?: ContentStatus;
  @IsOptional() @Type(() => Boolean) @IsBoolean() missingAudio?: boolean;
  @IsOptional() @IsIn(['ai', 'manual', 'csv', 'seed']) source?: string;
}

export class ImportCsvDto {
  @IsString() @MinLength(1) csv: string;
  /** true: chỉ kiểm tra, không ghi */
  @IsOptional() @IsBoolean() dryRun?: boolean;
}

export class BulkStatusDto {
  @IsArray() @IsString({ each: true }) ids: string[];
  @IsEnum(ContentStatus) status: ContentStatus;
}
