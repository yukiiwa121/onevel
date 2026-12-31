import { getCsrfToken } from './csrf'
import { buildHotelFormData, buildHotelEditFormData, } from '../utils/hotelFormData'
import type { PublicHotelSpot } from '../types/spot'

import type {
    HotelFormData,
    HotelCreateResponse,
    HotelFieldError,
    HotelListItem,
    HotelPagination,
    HotelListResponse,
    HotelListParams,
    HotelExperienceDetail,
    HotelDogAcceptanceDetail,
    HotelFaqDetail,
    HotelImageDetail,
    HotelDetail,
    HotelDetailResponse,
    HotelEditFormData,
    HotelUpdateResponse,
    HotelDeleteResponse,
    PublicHotelListItem,
    PublicHotelListResponse,
    PublicHotelListParams,
    PublicHotelExperienceDetail,
    PublicHotelDogAcceptanceDetail,
    PublicHotelDetail,
    PublicHotelDetailResponse,
} from '../types/hotel'

import type { Experience, DogSize } from '../types/master'

export class HotelApiError extends Error {
    readonly status: number
    readonly errors: HotelFieldError[]

    constructor(
        message: string,
        status: number,
        errors: HotelFieldError[] = [],
    ) {
        super(message)

        this.name = 'HotelApiError'
        this.status = status
        this.errors = errors
    }
}

function isRecord(
    value: unknown,
): value is Record<string, unknown> {
    return (
        typeof value === 'object' &&
        value !== null &&
        !Array.isArray(value)
    )
}

// IDの検証
function isValidId(
    value: unknown,
): value is number {
    return (
        typeof value === 'number' &&
        Number.isSafeInteger(value) &&
        value > 0
    )
}

// nullを許容する文字列の検証
function isNullableString(
    value: unknown,
): value is string | null {
    return (
        value === null ||
        typeof value === 'string'
    )
}

// 1以上の整数の検証
function isPositiveInteger(
    value: unknown,
): value is number {
    return (
        typeof value === 'number' &&
        Number.isSafeInteger(value) &&
        value >= 1
    )
}

function isHotelFieldError(
    value: unknown,
): value is HotelFieldError {
    return (
        isRecord(value) &&
        typeof value.field === 'string' &&
        typeof value.message === 'string'
    )
}

function isHotelCreateResponse(
    value: unknown,
): value is HotelCreateResponse {
    if (!isRecord(value)) return false

    const hotel = value.hotel

    return (
        typeof value.message === 'string' &&
        isRecord(hotel) &&
        typeof hotel.id === 'number' &&
        Number.isSafeInteger(hotel.id) &&
        hotel.id > 0 &&
        typeof hotel.name === 'string' &&
        typeof hotel.published === 'boolean'
    )
}

// 宿一覧の宿情報を検証
function isHotelListItem(
    value: unknown,
): value is HotelListItem {
    return (
        isRecord(value) &&
        typeof value.id === 'number' &&
        Number.isSafeInteger(value.id) &&
        value.id > 0 &&
        typeof value.name === 'string' &&
        typeof value.prefecture_name === 'string' &&
        typeof value.address === 'string' &&
        typeof value.published === 'boolean' &&
        typeof value.updated_at === 'string'
    )
}

// ページネーション情報を検証
function isHotelPagination(
    value: unknown,
): value is HotelPagination {
    return (
        isRecord(value) &&
        typeof value.current_page === 'number' &&
        Number.isSafeInteger(value.current_page) &&
        value.current_page >= 1 &&
        typeof value.per_page === 'number' &&
        Number.isSafeInteger(value.per_page) &&
        value.per_page >= 1 &&
        typeof value.total_count === 'number' &&
        Number.isSafeInteger(value.total_count) &&
        value.total_count >= 0 &&
        typeof value.total_pages === 'number' &&
        Number.isSafeInteger(value.total_pages) &&
        value.total_pages >= 0
    )
}

// 宿一覧取得APIのレスポンスを検証
function isHotelListResponse(
    value: unknown,
): value is HotelListResponse {
    return (
        isRecord(value) &&
        Array.isArray(value.hotels) &&
        value.hotels.every(isHotelListItem) &&
        isHotelPagination(value.pagination)
    )
}

// 登録済みの体験カテゴリー情報を検証
function isHotelExperienceDetail(
    value: unknown,
): value is HotelExperienceDetail {
    return (
        isRecord(value) &&
        isValidId(value.id) &&
        isValidId(value.experience_id) &&
        typeof value.description === 'string'
    )
}

// 登録済みの犬種別受け入れ条件を検証
function isHotelDogAcceptanceDetail(
    value: unknown,
): value is HotelDogAcceptanceDetail {
    return (
        isRecord(value) &&
        isValidId(value.id) &&
        isValidId(value.dog_breed_id) &&
        typeof value.accepted === 'boolean' &&
        (
            value.max_dogs === null ||
            isValidId(value.max_dogs)
        ) &&
        isNullableString(value.weight_limit) &&
        isNullableString(value.notes)
    )
}

// 登録済みのFAQ情報を検証
function isHotelFaqDetail(
    value: unknown,
): value is HotelFaqDetail {
    return (
        isRecord(value) &&
        isValidId(value.id) &&
        typeof value.question === 'string' &&
        typeof value.answer === 'string' &&
        isPositiveInteger(value.sort_order)
    )
}

// 登録済みの宿画像情報を検証
function isHotelImageDetail(
    value: unknown,
): value is HotelImageDetail {
    return (
        isRecord(value) &&
        isValidId(value.id) &&
        typeof value.image_url === 'string' &&
        value.image_url.trim().length > 0 &&
        (
            value.experience_id === null ||
            isValidId(value.experience_id)
        ) &&
        isNullableString(value.caption) &&
        isPositiveInteger(value.sort_order) &&
        typeof value.is_primary === 'boolean'
    )
}

// 管理者用宿詳細情報を検証
function isHotelDetail(
    value: unknown,
): value is HotelDetail {
    return (
        isRecord(value) &&

        // 基本情報
        isValidId(value.id) &&
        typeof value.name === 'string' &&
        isValidId(value.prefecture_id) &&
        typeof value.address === 'string' &&
        isNullableString(value.description) &&
        isNullableString(value.phone) &&
        isNullableString(value.latitude) &&
        isNullableString(value.longitude) &&

        // 客室と料金
        isNullableString(value.price_summary) &&
        isNullableString(value.dog_additional_fee) &&
        isNullableString(value.check_in) &&
        isNullableString(value.check_out) &&

        // 愛犬の宿泊条件
        isNullableString(value.dog_stay_conditions) &&

        // サイズ別受け入れ条件
        typeof value.accepts_small_dogs === 'boolean' &&
        typeof value.accepts_medium_dogs === 'boolean' &&
        typeof value.accepts_large_dogs === 'boolean' &&
        typeof value.accepts_giant_dogs === 'boolean' &&

        // 人用設備・基本情報
        isNullableString(value.facilities) &&
        isNullableString(value.amenities) &&
        isNullableString(value.parking_info) &&
        isNullableString(value.access_info) &&

        // 愛犬用設備・アメニティ
        isNullableString(value.dog_facilities) &&
        isNullableString(value.dog_amenities) &&

        // 外部リンク
        isNullableString(value.reservation_url) &&
        isNullableString(value.website_url) &&

        // 公開設定
        typeof value.published === 'boolean' &&

        // 関連データ
        Array.isArray(value.spot_ids) &&
        value.spot_ids.every(isValidId) &&
        Array.isArray(value.hotel_experiences) &&
        value.hotel_experiences.every(
            isHotelExperienceDetail,
        ) &&
        Array.isArray(value.hotel_dog_acceptances) &&
        value.hotel_dog_acceptances.every(
            isHotelDogAcceptanceDetail,
        ) &&
        Array.isArray(value.hotel_faqs) &&
        value.hotel_faqs.every(isHotelFaqDetail) &&
        Array.isArray(value.hotel_images) &&
        value.hotel_images.every(isHotelImageDetail)
    )
}

// 宿詳細取得APIのレスポンスを検証
function isHotelDetailResponse(
    value: unknown,
): value is HotelDetailResponse {
    return (
        isRecord(value) &&
        isHotelDetail(value.hotel)
    )
}

// 宿削除APIのレスポンスを検証
function isHotelDeleteResponse(
    value: unknown,
): value is HotelDeleteResponse {
    return (
        isRecord(value) &&
        typeof value.message === 'string' &&
        value.message.trim().length > 0
    )
}

// 体験カテゴリーマスター情報を検証
function isExperience(
    value: unknown,
): value is Experience {
    return (
        isRecord(value) &&
        isValidId(value.id) &&
        typeof value.name === 'string' &&
        typeof value.slug === 'string'
    )
}

// 犬のサイズ区分を検証
function isDogSize(
    value: unknown,
): value is DogSize {
    return (
        value === 'small' ||
        value === 'medium' ||
        value === 'large' ||
        value === 'giant'
    )
}

// 一般閲覧者用宿一覧の宿情報を検証
function isPublicHotelListItem(
    value: unknown,
): value is PublicHotelListItem {
    return (
        isRecord(value) &&
        isValidId(value.id) &&
        typeof value.name === 'string' &&
        typeof value.prefecture_name === 'string' &&
        typeof value.address === 'string' &&
        isNullableString(value.description) &&
        isNullableString(value.price_summary) &&
        Array.isArray(value.experiences) &&
        value.experiences.every(isExperience) &&
        isNullableString(value.image_url)
    )
}

// 一般閲覧者用宿一覧取得APIのレスポンスを検証
function isPublicHotelListResponse(
    value: unknown,
): value is PublicHotelListResponse {
    return (
        isRecord(value) &&
        Array.isArray(value.hotels) &&
        value.hotels.every(isPublicHotelListItem) &&
        isHotelPagination(value.pagination)
    )
}

// 一般閲覧者用の体験カテゴリー情報を検証
function isPublicHotelExperienceDetail(
    value: unknown,
): value is PublicHotelExperienceDetail {
    return (
        isRecord(value) &&
        isValidId(value.experience_id) &&
        typeof value.name === 'string' &&
        typeof value.slug === 'string' &&
        typeof value.description === 'string'
    )
}

// 一般閲覧者用の犬種別受け入れ条件を検証
function isPublicHotelDogAcceptanceDetail(
    value: unknown,
): value is PublicHotelDogAcceptanceDetail {
    return (
        isRecord(value) &&
        isValidId(value.dog_breed_id) &&
        typeof value.name === 'string' &&
        isDogSize(value.size) &&
        typeof value.accepted === 'boolean' &&
        (
            value.max_dogs === null ||
            isValidId(value.max_dogs)
        ) &&
        isNullableString(value.weight_limit) &&
        isNullableString(value.notes)
    )
}

// 一般閲覧者用の周辺スポット情報を検証
function isPublicHotelSpot(
    value: unknown,
): value is PublicHotelSpot {
    return (
        isRecord(value) &&
        isValidId(value.id) &&
        typeof value.name === 'string' &&
        isRecord(value.spot_category) &&
        typeof value.spot_category.icon === 'string' &&
        typeof value.spot_category.color === 'string' &&
        /^#[0-9a-fA-F]{6}$/.test(value.spot_category.color)
    )
}

// 一般閲覧者用宿詳細情報を検証
function isPublicHotelDetail(
    value: unknown,
): value is PublicHotelDetail {
    return (
        isRecord(value) &&

        // 基本情報
        isValidId(value.id) &&
        typeof value.name === 'string' &&
        isValidId(value.prefecture_id) &&
        typeof value.prefecture_name === 'string' &&
        typeof value.address === 'string' &&
        isNullableString(value.description) &&
        isNullableString(value.phone) &&

        // 客室と料金
        isNullableString(value.price_summary) &&
        isNullableString(value.dog_additional_fee) &&
        isNullableString(value.check_in) &&
        isNullableString(value.check_out) &&

        // 愛犬の宿泊条件
        isNullableString(value.dog_stay_conditions) &&

        // サイズ別受け入れ条件
        typeof value.accepts_small_dogs === 'boolean' &&
        typeof value.accepts_medium_dogs === 'boolean' &&
        typeof value.accepts_large_dogs === 'boolean' &&
        typeof value.accepts_giant_dogs === 'boolean' &&

        // 人用設備・基本情報
        isNullableString(value.facilities) &&
        isNullableString(value.amenities) &&
        isNullableString(value.parking_info) &&
        isNullableString(value.access_info) &&

        // 愛犬用設備・アメニティ
        isNullableString(value.dog_facilities) &&
        isNullableString(value.dog_amenities) &&

        // 外部リンク
        isNullableString(value.reservation_url) &&
        isNullableString(value.website_url) &&

        // 関連データ
        Array.isArray(value.spots) &&
        value.spots.every(isPublicHotelSpot) &&
        Array.isArray(value.hotel_experiences) &&
        value.hotel_experiences.every(
            isPublicHotelExperienceDetail,
        ) &&
        Array.isArray(value.hotel_dog_acceptances) &&
        value.hotel_dog_acceptances.every(
            isPublicHotelDogAcceptanceDetail,
        ) &&
        Array.isArray(value.hotel_faqs) &&
        value.hotel_faqs.every(isHotelFaqDetail) &&
        Array.isArray(value.hotel_images) &&
        value.hotel_images.every(isHotelImageDetail)
    )
}

// 一般閲覧者用宿詳細取得APIのレスポンスを検証
function isPublicHotelDetailResponse(
    value: unknown,
): value is PublicHotelDetailResponse {
    return (
        isRecord(value) &&
        isPublicHotelDetail(value.hotel)
    )
}

export async function createHotel(
    data: HotelFormData,
 ): Promise<HotelCreateResponse> {

    const csrfToken = await getCsrfToken()
    const formData = buildHotelFormData(data)

    let response: Response

    try {
        response = await fetch('/api/v1/admin/hotels', {
            method: 'POST',
            credentials: 'include',

            headers: {
                Accept: 'application/json',
                'X-CSRF-Token': csrfToken,
            },

            body: formData,
        })
    } catch (error) {
        throw new Error(
            '宿登録APIとの通信に失敗しました。' +
            '登録済みの可能性があるため、再登録前に確認してください。',
            { cause: error },
        )
    }

    const responseData: unknown =
        await response.json().catch(() => null)

    // エラーレスポンス
    if (!response.ok) {
        const message =
            isRecord(responseData) &&
            typeof responseData.error === 'string'
                ? responseData.error
                : '宿の登録に失敗しました'

        const errors =
            isRecord(responseData) &&
            Array.isArray(responseData.errors)
                ? responseData.errors.filter(isHotelFieldError)
                : []

        throw new HotelApiError(
            message,
            response.status,
            errors,
        )
    }

    // 成功レスポンスの検証
    if (!isHotelCreateResponse(responseData)) {
        throw new Error(
            '登録結果を確認できませんでした。' +
            '再登録前に宿が保存されているか確認してください。',
        )
    }

    return responseData
}

// 管理者用宿一覧の取得
export async function getAdminHotels(
    params: HotelListParams = {},
    signal?: AbortSignal,
 ): Promise<HotelListResponse> {

    // 検索パラメータの組み立て
    const searchParams = new URLSearchParams()

    if (params.keyword?.trim()) {
        searchParams.set(
            'keyword',
            params.keyword.trim(),
        )
    }

    if (params.published !== undefined) {
        searchParams.set(
            'published',
            params.published,
        )
    }

    if (params.page !== undefined) {
        searchParams.set(
            'page',
            String(params.page),
        )
    }

    const query = searchParams.toString()

    const endpoint = query
        ? `/api/v1/admin/hotels?${query}`
        : '/api/v1/admin/hotels'

    let response: Response

    // API通信
    try {
        response = await fetch(endpoint, {
            method: 'GET',
            credentials: 'include',
            headers: {
                Accept: 'application/json',
            },
            cache: 'no-store',
            signal,
        })
    } catch (error) {
        if (signal?.aborted) {
            throw error
        }

        throw new Error(
            '宿一覧の取得中に通信エラーが発生しました',
            { cause: error },
        )
    }

    // JSONレスポンスの取得
    let responseData: unknown

    try {
        responseData = await response.json()
    } catch (error) {
        if (signal?.aborted) {
            throw error
        }

        responseData = null
    }

    // HTTPエラーの処理
    if (!response.ok) {
        const message =
            isRecord(responseData) &&
            typeof responseData.error === 'string' &&
            responseData.error.trim().length > 0
                ? responseData.error
                : '宿一覧の取得に失敗しました'

        throw new HotelApiError(
            message,
            response.status,
        )
    }

    // 成功レスポンスの検証
    if (!isHotelListResponse(responseData)) {
        throw new Error(
            '宿一覧のレスポンス形式が不正です',
        )
    }

    return responseData
}

// 管理者用宿詳細情報の取得
export async function getAdminHotel(
    id: number,
    signal?: AbortSignal,
 ): Promise<HotelDetailResponse> {

    // 宿IDの検証
    if (!isValidId(id)) {
        throw new Error(
            '宿IDが不正です',
        )
    }

    let response: Response

    // API通信
    try {
        response = await fetch(
            `/api/v1/admin/hotels/${id}`,
            {
                method: 'GET',
                credentials: 'include',
                headers: {
                    Accept: 'application/json',
                },
                cache: 'no-store',
                signal,
            },
        )
    } catch (error) {
        if (signal?.aborted) {
            throw error
        }

        throw new Error(
            '宿詳細情報の取得中に通信エラーが発生しました',
            { cause: error },
        )
    }

    // JSONレスポンスの取得
    let responseData: unknown

    try {
        responseData = await response.json()
    } catch (error) {
        if (signal?.aborted) {
            throw error
        }

        responseData = null
    }

    // HTTPエラーの処理
    if (!response.ok) {
        const message =
            isRecord(responseData) &&
            typeof responseData.error === 'string' &&
            responseData.error.trim().length > 0
                ? responseData.error
                : '宿詳細情報の取得に失敗しました'

        throw new HotelApiError(
            message,
            response.status,
        )
    }

    // 成功レスポンスの検証
    if (!isHotelDetailResponse(responseData)) {
        throw new Error(
            '宿詳細情報のレスポンス形式が不正です',
        )
    }

    return responseData
}

// 管理者用宿更新API
export async function updateHotel(
    id: number,
    data: HotelEditFormData,
 ): Promise<HotelUpdateResponse> {

    // 宿IDの検証
    if (!isValidId(id)) {
        throw new Error(
            '宿IDが不正です',
        )
    }

    // CSRFトークンの取得
    const csrfToken = await getCsrfToken()

    // 編集用FormDataの生成
    const formData = buildHotelEditFormData(data)

    let response: Response

    // API通信
    try {
        response = await fetch(
            `/api/v1/admin/hotels/${id}`,
            {
                method: 'PATCH',
                credentials: 'include',
                headers: {
                    Accept: 'application/json',
                    'X-CSRF-Token': csrfToken,
                },
                body: formData,
            },
        )
    } catch (error) {
        throw new Error(
            '宿更新APIとの通信に失敗しました。' +
            '更新済みの可能性があるため、再更新前に確認してください。',
            { cause: error },
        )
    }

    // JSONレスポンスの取得
    const responseData: unknown =
        await response.json().catch(() => null)

    // HTTPエラーの処理
    if (!response.ok) {
        const message =
            isRecord(responseData) &&
            typeof responseData.error === 'string' &&
            responseData.error.trim().length > 0
                ? responseData.error
                : '宿の更新に失敗しました'

        const errors =
            isRecord(responseData) &&
            Array.isArray(responseData.errors)
                ? responseData.errors.filter(
                    isHotelFieldError,
                )
                : []

        throw new HotelApiError(
            message,
            response.status,
            errors,
        )
    }

    // 成功レスポンスの検証
    if (!isHotelCreateResponse(responseData)) {
        throw new Error(
            '更新結果を確認できませんでした。' +
            '再更新前に宿が更新されているか確認してください。',
        )
    }

    return responseData
}

// 管理者用宿削除API
export async function deleteHotel(
    id: number,
 ): Promise<HotelDeleteResponse> {

    // 宿IDの検証
    if (!isValidId(id)) {
        throw new Error(
            '宿IDが不正です',
        )
    }

    // CSRFトークンの取得
    const csrfToken = await getCsrfToken()

    let response: Response

    // API通信
    try {
        response = await fetch(
            `/api/v1/admin/hotels/${id}`,
            {
                method: 'DELETE',
                credentials: 'include',
                headers: {
                    Accept: 'application/json',
                    'X-CSRF-Token': csrfToken,
                },
            },
        )
    } catch (error) {
        throw new Error(
            '宿削除APIとの通信に失敗しました。' +
            '削除済みの可能性があるため、再削除前に確認してください。',
            { cause: error },
        )
    }

    // JSONレスポンスの取得
    const responseData: unknown =
        await response.json().catch(() => null)

    // HTTPエラーの処理
    if (!response.ok) {
        const message =
            isRecord(responseData) &&
            typeof responseData.error === 'string' &&
            responseData.error.trim().length > 0
                ? responseData.error
                : '宿の削除に失敗しました'

        throw new HotelApiError(
            message,
            response.status,
        )
    }

    // 成功レスポンスの検証
    if (!isHotelDeleteResponse(responseData)) {
        throw new Error(
            '削除結果を確認できませんでした。' +
            '再削除前に宿が削除されているか確認してください。',
        )
    }

    return responseData
}


// 一般閲覧者用宿一覧の取得
export async function getPublicHotels(
    params: PublicHotelListParams = {},
    signal?: AbortSignal,
): Promise<PublicHotelListResponse> {

    // 検索パラメータの組み立て
    const searchParams = new URLSearchParams()

    if (params.page !== undefined) {
        searchParams.set(
            'page',
            String(params.page),
        )
    }

    if (params.experiences?.length) {
        searchParams.set(
            'experiences',
            params.experiences.join(',')
        )
    }

    // 犬種検索パラメータ
    if (params.dog_breed_ids?.length) {
        searchParams.set(
            'dog_breed_ids',
            params.dog_breed_ids.join(','),
        )
    }

    // 都道府県検索パラメータ
    if (params.prefecture_ids?.length) {
        searchParams.set(
            'prefecture_ids',
            params.prefecture_ids.join(','),
        )
    }

    const query = searchParams.toString()

    const endpoint = query
        ? `/api/v1/hotels?${query}`
        : '/api/v1/hotels'

    let response: Response

    // API通信
    try {
        response = await fetch(endpoint, {
            method: 'GET',
            headers: {
                Accept: 'application/json',
            },
            cache: 'no-store',
            signal,
        })
    } catch (error) {
        if (signal?.aborted) {
            throw error
        }

        throw new Error(
            '宿一覧の取得中に通信エラーが発生しました',
            { cause: error },
        )
    }

    // JSONレスポンスの取得
    let responseData: unknown

    try {
        responseData = await response.json()
    } catch (error) {
        if (signal?.aborted) {
            throw error
        }

        responseData = null
    }

    // HTTPエラーの処理
    if (!response.ok) {
        const message =
            isRecord(responseData) &&
            typeof responseData.error === 'string' &&
            responseData.error.trim().length > 0
                ? responseData.error
                : '宿一覧の取得に失敗しました'

        throw new HotelApiError(
            message,
            response.status,
        )
    }

    // 成功レスポンスの検証
    if (!isPublicHotelListResponse(responseData)) {
        throw new Error(
            '宿一覧のレスポンス形式が不正です',
        )
    }

    return responseData
}


// 一般閲覧者用宿詳細の取得
export async function getPublicHotel(
    id: number,
    signal?: AbortSignal,
): Promise<PublicHotelDetailResponse> {

    // 宿IDの検証
    if (!isValidId(id)) {
        throw new Error('宿IDが不正です')
    }

    let response: Response

    // API通信
    try {
        response = await fetch(`/api/v1/hotels/${id}`, {
            method: 'GET',
            headers: {
                Accept: 'application/json',
            },
            cache: 'no-store',
            signal,
        })
    } catch (error) {
        if (signal?.aborted) {
            throw error
        }

        throw new Error(
            '宿詳細の取得中に通信エラーが発生しました',
            { cause: error },
        )
    }

    // JSONレスポンスの取得
    let responseData: unknown

    try {
        responseData = await response.json()
    } catch (error) {
        if (signal?.aborted) {
            throw error
        }

        responseData = null
    }

    // HTTPエラーの処理
    if (!response.ok) {
        const message =
            isRecord(responseData) &&
            typeof responseData.error === 'string' &&
            responseData.error.trim().length > 0
                ? responseData.error
                : '宿詳細の取得に失敗しました'

        throw new HotelApiError(
            message,
            response.status,
        )
    }

    // 成功レスポンスの検証
    if (!isPublicHotelDetailResponse(responseData)) {
        throw new Error(
            '宿詳細のレスポンス形式が不正です',
        )
    }

    return responseData
}
