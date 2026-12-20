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
    hotel_experiences: HotelExperienceFormData[]
    hotel_dog_acceptances: HotelDogAcceptanceFormData[]
    hotel_faqs: HotelFaqFormData[]
    hotel_images: HotelImageFormData[]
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