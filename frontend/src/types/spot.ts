import type {
    HotelPagination,
    HotelListParams,
    HotelFieldError,
} from './hotel'

import type { SpotCategory } from './master'

// スポットカテゴリーの基本情報
// スポットカテゴリーの基本情報
export type SpotCategorySummary = Pick<
    SpotCategory,
    'id' | 'name' | 'icon' | 'color'
>

// 管理者向けスポット一覧
export type SpotListItem = {
    id: number
    name: string
    prefecture_name: string
    spot_category: SpotCategorySummary
    published: boolean
    updated_at: string
}

// 管理者向けスポット詳細
export type SpotDetail = {
    id: number
    name: string
    prefecture_id: number
    experience_id: number | null
    spot_category_id: number
    address: string | null
    latitude: string | null
    longitude: string | null
    description: string | null
    website_url: string | null
    published: boolean
}

// スポット登録・編集フォーム
export type SpotFormData = {
    name: string
    prefecture_id: string
    experience_id: string
    spot_category_id: string
    address: string
    latitude: string
    longitude: string
    description: string
    website_url: string
    published: boolean
}

// スポット一覧の検索条件
export type SpotSearchParams = HotelListParams

// ページネーション
export type SpotPagination = HotelPagination

// スポット一覧レスポンス
export type SpotListResponse = {
    spots: SpotListItem[]
    pagination: SpotPagination
}

// スポット詳細レスポンス
export type SpotDetailResponse = {
    spot: SpotDetail
}

// スポット登録・更新レスポンス
export type SpotSaveResponse = {
    message: string
    spot: SpotDetail
}

// スポット削除レスポンス
export type SpotDeleteResponse = {
    message: string
}

// フィールドエラー
export type SpotFieldError = HotelFieldError

// APIエラーレスポンス
export type SpotErrorResponse = {
    error: string
    errors?: SpotFieldError[]
}

// 一般向け宿詳細の周辺スポット
export type PublicHotelSpot = {
    id: number
    name: string
    spot_category: Pick<SpotCategory, 'icon' | 'color'>
}