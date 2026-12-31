import type {
    DogProfile,
    DogProfileFormData,
    DogProfilesResponse,
    DogProfileSaveResponse,
    DogProfileDeleteResponse,
    DogProfileFieldError,
    DogProfileErrorResponse,
} from '../types/dogProfile'

import { getCsrfToken } from './csrf'

// 愛犬プロフィールAPIのエラー
export class DogProfileApiError extends Error {
    readonly status: number
    readonly errors: DogProfileFieldError[]

    constructor(
        message: string,
        status: number,
        errors: DogProfileFieldError[] = [],
    ) {
        super(message)

        this.name = 'DogProfileApiError'
        this.status = status
        this.errors = errors
    }
}

// APIエラーの共通処理
async function handleApiError(
    response: Response,
    fallbackMessage: string,
): Promise<never> {
    const data = await response.json().catch(
        () => null,
    ) as DogProfileErrorResponse | null

    throw new DogProfileApiError(
        typeof data?.error === 'string'
            ? data.error
            : fallbackMessage,
        response.status,
        Array.isArray(data?.errors)
            ? data.errors
            : [],
    )
}

// 愛犬プロフィール一覧取得
export async function getDogProfiles(
    signal?: AbortSignal,
): Promise<DogProfile[]> {
    const response = await fetch('/api/v1/dog_profiles', {
        method: 'GET',
        credentials: 'include',
        headers: {
            Accept: 'application/json',
        },
        cache: 'no-store',
        signal,
    })

    if (!response.ok) {
        return handleApiError(
            response,
            '愛犬プロフィールの取得に失敗しました',
        )
    }

    const data: DogProfilesResponse = await response.json()

    return data.dog_profiles
}

// 愛犬プロフィール用FormDataを生成
function buildDogProfileFormData(
    data: DogProfileFormData,
): FormData {
    const formData = new FormData()

    // 基本情報
    formData.append(
        'dog_profile[name]',
        data.name.trim(),
    )

    formData.append(
        'dog_profile[dog_breed_id]',
        data.dog_breed_id,
    )

    formData.append(
        'dog_profile[gender]',
        data.gender,
    )

    formData.append(
        'dog_profile[birthday]',
        data.birthday,
    )

    formData.append(
        'dog_profile[weight]',
        data.weight.trim(),
    )

    // 旅行メモ・注意事項
    formData.append(
        'dog_profile[travel_memo]',
        data.travel_memo,
    )

    formData.append(
        'dog_profile[travel_notes]',
        data.travel_notes,
    )

    // 写真の登録・変更
    if (data.photo !== null) {
        formData.append(
            'dog_profile[photo]',
            data.photo,
        )
    }

    // 既存写真の削除
    if (data.remove_photo) {
        formData.append(
            'dog_profile[remove_photo]',
            'true',
        )
    }

    return formData
}

// 愛犬プロフィール新規登録
export async function createDogProfile(
    data: DogProfileFormData,
): Promise<DogProfileSaveResponse> {
    const csrfToken = await getCsrfToken()

    const response = await fetch('/api/v1/dog_profiles', {
        method: 'POST',
        credentials: 'include',
        headers: {
            Accept: 'application/json',
            'X-CSRF-Token': csrfToken,
        },
        body: buildDogProfileFormData(data),
    })

    if (!response.ok) {
        return handleApiError(
            response,
            '愛犬プロフィールの登録に失敗しました',
        )
    }

    return response.json()
}

// 愛犬プロフィール更新
export async function updateDogProfile(
    id: number,
    data: DogProfileFormData,
): Promise<DogProfileSaveResponse> {
    const csrfToken = await getCsrfToken()

    const response = await fetch(
        `/api/v1/dog_profiles/${id}`,
        {
            method: 'PATCH',
            credentials: 'include',
            headers: {
                Accept: 'application/json',
                'X-CSRF-Token': csrfToken,
            },
            body: buildDogProfileFormData(data),
        },
    )

    if (!response.ok) {
        return handleApiError(
            response,
            '愛犬プロフィールの更新に失敗しました',
        )
    }

    return response.json()
}

// 愛犬プロフィール削除
export async function deleteDogProfile(
    id: number,
): Promise<DogProfileDeleteResponse> {
    const csrfToken = await getCsrfToken()

    const response = await fetch(
        `/api/v1/dog_profiles/${id}`,
        {
            method: 'DELETE',
            credentials: 'include',
            headers: {
                Accept: 'application/json',
                'X-CSRF-Token': csrfToken,
            },
        },
    )

    if (!response.ok) {
        return handleApiError(
            response,
            '愛犬プロフィールの削除に失敗しました',
        )
    }

    return response.json()
}