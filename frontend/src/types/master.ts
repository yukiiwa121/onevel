// 地方区分
export type Region =
    | 'hokkaido'
    | 'tohoku'
    | 'kanto'
    | 'chubu'
    | 'kinki'
    | 'chugoku'
    | 'shikoku'
    | 'kyusyu_okinawa'

// 犬のサイズ区分
export type DogSize =
    | 'small'
    | 'medium'
    | 'large'
    | 'giant'

// 都道府県
export type Prefecture = {
    id: number
    name: string
    region: Region
}

// 体験カテゴリー
export type Experience = {
    id: number
    name: string
    slug: string
}

// 宿件数付き体験カテゴリー
export type ExperienceWithHotelCount = Experience & {
    hotel_count: number
}

// 犬種
export type DogBreed = {
    id: number
    name: string
    size: DogSize
}

// 都道府県取得APIのレスポンス
export type PrefecturesResponse = {
    prefectures: Prefecture[]
}

// 体験カテゴリー取得APIのレスポンス
export type ExperiencesResponse = {
    experiences: ExperienceWithHotelCount[]
}

// 犬種取得APIのレスポンス
export type DogBreedsResponse = {
    dog_breeds: DogBreed[]
}

// 宿登録フォームで使用するマスターデータ
export type HotelMasterData = {
    prefectures: Prefecture[]
    experiences: Experience[]
    dog_breeds: DogBreed[]
}

// スポットカテゴリー
export type SpotCategory = {
    id: number
    name: string
    slug: string
    icon: string
    color: string
    sort_order: number
}

// スポットカテゴリー取得APIのレスポンス
export type SpotCategoriesResponse = {
    spot_categories: SpotCategory[]
}

// スポット登録フォームで使用するマスターデータ
export type SpotMasterData = {
    prefectures: Prefecture[]
    experiences: Experience[]
    spot_categories: SpotCategory[]
}