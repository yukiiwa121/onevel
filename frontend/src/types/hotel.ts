import type { Experience, DogSize } from './master'
import type { PublicHotelSpot } from './spot'
export type HotelFormMode = 'create' | 'edit'

// 体験カテゴリーの登録情報
export type HotelExperienceFormData = {
    experience_id: string
    description: string
}

// 犬種別受け入れ条件
export type HotelDogAcceptanceFormData = {
    dog_breed_id: string
    accepted: boolean
    max_dogs: string
    weight_limit: string
    notes: string
}

// FAQの登録情報
export type HotelFaqFormData = {
    client_id: string
    question: string
    answer: string
    sort_order: number
}

// 宿画像の登録情報
export type HotelImageFormData = {
    client_id: string
    image: File
    experience_id: string
    caption: string
    sort_order: number
    is_primary: boolean
}

// 登録済みの宿画像の編集情報
export type ExistingHotelImageFormData = {
    id: number
    image_url: string
    experience_id: string
    caption: string
    sort_order: number
    is_primary: boolean
}

// 画像カードで使用する共通画像型
export type HotelImageItem =
    | (HotelImageFormData & {
        kind: 'new'
    })
    | (ExistingHotelImageFormData & {
        kind: 'existing'
        client_id: string
    })

// 宿登録フォーム全体
export type HotelFormData = {
    // 基本情報
    name: string
    prefecture_id: string
    address: string
    description: string
    phone: string
    latitude: string
    longitude: string

    // 客室と料金
    price_summary: string
    dog_additional_fee: string
    check_in: string
    check_out: string

    // 愛犬の宿泊条件
    dog_stay_conditions: string

    // サイズ別受け入れ条件
    accepts_small_dogs: boolean
    accepts_medium_dogs: boolean
    accepts_large_dogs: boolean
    accepts_giant_dogs: boolean

    // 人用設備・基本情報
    facilities: string
    amenities: string
    parking_info: string
    access_info: string

    // 愛犬用設備・アメニティ
    dog_facilities: string
    dog_amenities: string

    // 外部リンク
    reservation_url: string
    website_url: string

    // 公開設定
    published: boolean

    // 関連データ
    spot_ids: number[]
    hotel_experiences: HotelExperienceFormData[]
    hotel_dog_acceptances: HotelDogAcceptanceFormData[]
    hotel_faqs: HotelFaqFormData[]
    hotel_images: HotelImageFormData[]
}

// 宿編集フォーム全体
export type HotelEditFormData = HotelFormData & {
    existing_hotel_images: ExistingHotelImageFormData[]
    deleted_hotel_image_ids: number[]
}

// 宿登録成功時のAPIレスポンス
export type HotelCreateResponse = {
    message: string
    hotel: {
        id: number
        name: string
        published: boolean
    }
}

// 入力項目ごとのエラー情報
export type HotelFieldError = {
    field: string
    message: string
}

// 宿登録失敗時のAPIレスポンス
export type HotelCreateErrorResponse = {
    error: string
    errors?: HotelFieldError[]
}

// フォームの入力エラー管理
export type HotelFormErrors = Record<string, string[]>

// 管理者用宿一覧の宿情報
export type HotelListItem = {
    id: number
    name: string
    prefecture_name: string
    address: string
    published: boolean
    updated_at: string
}

// 宿一覧のページネーション情報
export type HotelPagination = {
    current_page: number
    per_page: number
    total_count: number
    total_pages: number
}

// 管理者用宿一覧取得時のAPIレスポンス
export type HotelListResponse = {
    hotels: HotelListItem[]
    pagination: HotelPagination
}

// 管理者用宿一覧の検索条件
export type HotelListParams = {
    keyword?: string
    published?: 'true' | 'false'
    page?: number
}

// 登録済みの体験カテゴリー情報
export type HotelExperienceDetail = {
    id: number
    experience_id: number
    description: string
}

// 登録済みの犬種別受け入れ条件
export type HotelDogAcceptanceDetail = {
    id: number
    dog_breed_id: number
    accepted: boolean
    max_dogs: number | null
    weight_limit: string | null
    notes: string | null
}

// 登録済みのFAQ情報
export type HotelFaqDetail = {
    id: number
    question: string
    answer: string
    sort_order: number
}

// 登録済みの宿画像情報
export type HotelImageDetail = {
    id: number
    image_url: string
    experience_id: number | null
    caption: string | null
    sort_order: number
    is_primary: boolean
}

// 管理者用宿詳細情報
export type HotelDetail = {
    // 基本情報
    id: number
    name: string
    prefecture_id: number
    address: string
    description: string | null
    phone: string | null
    latitude: string | null
    longitude: string | null

    // 客室と料金
    price_summary: string | null
    dog_additional_fee: string | null
    check_in: string | null
    check_out: string | null

    // 愛犬の宿泊条件
    dog_stay_conditions: string | null

    // サイズ別受け入れ条件
    accepts_small_dogs: boolean
    accepts_medium_dogs: boolean
    accepts_large_dogs: boolean
    accepts_giant_dogs: boolean

    // 人用設備・基本情報
    facilities: string | null
    amenities: string | null
    parking_info: string | null
    access_info: string | null

    // 愛犬用設備・アメニティ
    dog_facilities: string | null
    dog_amenities: string | null

    // 外部リンク
    reservation_url: string | null
    website_url: string | null

    // 公開設定
    published: boolean

    // 関連データ
    spot_ids: number[]
    hotel_experiences: HotelExperienceDetail[]
    hotel_dog_acceptances: HotelDogAcceptanceDetail[]
    hotel_faqs: HotelFaqDetail[]
    hotel_images: HotelImageDetail[]
}

// 管理者用宿詳細取得時のAPIレスポンス
export type HotelDetailResponse = {
    hotel: HotelDetail
}

// 宿更新成功時のAPIレスポンス
export type HotelUpdateResponse = HotelCreateResponse

// 宿更新失敗時のAPIレスポンス
export type HotelUpdateErrorResponse = HotelCreateErrorResponse

// 宿削除成功時のAPIレスポンス
export type HotelDeleteResponse = {
    message: string
}


// 一般閲覧者用宿一覧の宿情報
export type PublicHotelListItem = {
    id: number
    name: string
    prefecture_name: string
    address: string
    description: string | null
    price_summary: string | null
    experiences: Experience[]
    image_url: string | null
}

// 一般閲覧者用宿一覧取得時のAPIレスポンス
export type PublicHotelListResponse = {
    hotels: PublicHotelListItem[]
    pagination: HotelPagination
}

// 一般閲覧者用宿一覧の取得条件
export type PublicHotelListParams = {
    page?: number
    experiences?: string[]
    dog_breed_ids?: number[]
    prefecture_ids?: number[]
}

// 一般閲覧者用の体験カテゴリー情報
export type PublicHotelExperienceDetail =
    Omit<HotelExperienceDetail, 'id'> & {
        name: string
        slug: string
    }

// 一般閲覧者用の犬種別受け入れ条件
export type PublicHotelDogAcceptanceDetail =
    Omit<HotelDogAcceptanceDetail, 'id'> & {
        name: string
        size: DogSize
    }

// 一般閲覧者用宿詳細情報
export type PublicHotelDetail = Omit<
    HotelDetail,
    | 'latitude'
    | 'longitude'
    | 'published'
    | 'spot_ids'
    | 'hotel_experiences'
    | 'hotel_dog_acceptances'
> & {
    prefecture_name: string
    spots: PublicHotelSpot[]
    hotel_experiences: PublicHotelExperienceDetail[]
    hotel_dog_acceptances: PublicHotelDogAcceptanceDetail[]
}

// 一般閲覧者用宿詳細取得時のAPIレスポンス
export type PublicHotelDetailResponse = {
    hotel: PublicHotelDetail
}
