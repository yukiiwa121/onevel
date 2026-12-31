import type { DogBreed } from './master'

// 愛犬の性別
export type DogGender = 'male' | 'female'

// 愛犬プロフィール
export type DogProfile = {
    id: number
    name: string
    dog_breed_id: number
    dog_breed: DogBreed
    gender: DogGender | null
    birthday: string
    weight: number | null
    travel_memo: string | null
    travel_notes: string | null
    photo_url: string | null
}

// 新規登録・編集共通フォーム
export type DogProfileFormData = {
    name: string
    dog_breed_id: string
    gender: DogGender | ''
    birthday: string
    weight: string
    travel_memo: string
    travel_notes: string
    photo: File | null
    remove_photo: boolean
}

// 愛犬プロフィール一覧取得時のレスポンス
export type DogProfilesResponse = {
    dog_profiles: DogProfile[]
}

// 愛犬プロフィール詳細取得時のレスポンス
export type DogProfileResponse = {
    dog_profile: DogProfile
}

// 新規登録・更新成功時のレスポンス
export type DogProfileSaveResponse = {
    message: string
    dog_profile: DogProfile
}

// 削除成功時のレスポンス
export type DogProfileDeleteResponse = {
    message: string
}

// APIの項目別エラー
export type DogProfileFieldError = {
    field: string
    message: string
}

// APIエラーレスポンス
export type DogProfileErrorResponse = {
    error: string
    errors?: DogProfileFieldError[]
}

// フォームの項目別エラー
export type DogProfileFormErrors = Partial<
    Record<keyof DogProfileFormData, string>
>