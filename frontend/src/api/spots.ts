import type {
    SpotCategorySummary,
    SpotListItem,
    SpotDetail,
    SpotFormData,
    SpotSearchParams,
    SpotPagination,
    SpotListResponse,
    SpotDetailResponse,
    SpotSaveResponse,
    SpotDeleteResponse,
    SpotFieldError,
} from '../types/spot'

import { getCsrfToken } from './csrf'

// スポットAPIのエラー
export class SpotApiError extends Error {
    readonly status: number
    readonly errors: SpotFieldError[]

    constructor(
        message: string,
        status: number,
        errors: SpotFieldError[] = [],
    ) {
        super(message)
        this.name = 'SpotApiError'
        this.status = status
        this.errors = errors
    }
}

const SPOTS_ENDPOINT = '/api/v1/admin/spots'

// オブジェクトの検証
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
function isValidId(value: unknown): value is number {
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

// 0以上の整数の検証
function isNonNegativeInteger(
    value: unknown,
): value is number {
    return (
        typeof value === 'number' &&
        Number.isSafeInteger(value) &&
        value >= 0
    )
}

// フィールドエラーの検証
function isSpotFieldError(
    value: unknown,
): value is SpotFieldError {
    return (
        isRecord(value) &&
        typeof value.field === 'string' &&
        typeof value.message === 'string'
    )
}

// スポットカテゴリー基本情報の検証
function isSpotCategorySummary(
    value: unknown,
): value is SpotCategorySummary {
    return (
        isRecord(value) &&
        isValidId(value.id) &&
        typeof value.name === 'string' &&
        typeof value.icon === 'string' &&
        typeof value.color === 'string' &&
        /^#[0-9a-fA-F]{6}$/.test(value.color)
    )
}

// スポット一覧情報の検証
function isSpotListItem(
    value: unknown,
): value is SpotListItem {
    return (
        isRecord(value) &&
        isValidId(value.id) &&
        typeof value.name === 'string' &&
        typeof value.prefecture_name === 'string' &&
        isSpotCategorySummary(value.spot_category) &&
        typeof value.published === 'boolean' &&
        typeof value.updated_at === 'string'
    )
}

// ページネーション情報の検証
function isSpotPagination(
    value: unknown,
): value is SpotPagination {
    return (
        isRecord(value) &&
        isValidId(value.current_page) &&
        isValidId(value.per_page) &&
        isNonNegativeInteger(value.total_count) &&
        isNonNegativeInteger(value.total_pages)
    )
}

// スポット一覧レスポンスの検証
function isSpotListResponse(
    value: unknown,
): value is SpotListResponse {
    return (
        isRecord(value) &&
        Array.isArray(value.spots) &&
        value.spots.every(isSpotListItem) &&
        isSpotPagination(value.pagination)
    )
}

// スポット詳細情報の検証
function isSpotDetail(
    value: unknown,
): value is SpotDetail {
    return (
        isRecord(value) &&
        isValidId(value.id) &&
        typeof value.name === 'string' &&
        isValidId(value.prefecture_id) &&
        (
            value.experience_id === null ||
            isValidId(value.experience_id)
        ) &&
        isValidId(value.spot_category_id) &&
        isNullableString(value.address) &&
        isNullableString(value.latitude) &&
        isNullableString(value.longitude) &&
        isNullableString(value.description) &&
        isNullableString(value.website_url) &&
        typeof value.published === 'boolean'
    )
}

// スポット詳細レスポンスの検証
function isSpotDetailResponse(
    value: unknown,
): value is SpotDetailResponse {
    return (
        isRecord(value) &&
        isSpotDetail(value.spot)
    )
}

// スポット登録・更新レスポンスの検証
function isSpotSaveResponse(
    value: unknown,
): value is SpotSaveResponse {
    return (
        isRecord(value) &&
        typeof value.message === 'string' &&
        isSpotDetail(value.spot)
    )
}

// スポット削除レスポンスの検証
function isSpotDeleteResponse(
    value: unknown,
): value is SpotDeleteResponse {
    return (
        isRecord(value) &&
        typeof value.message === 'string'
    )
}

// スポットAPI通信の共通処理
async function requestSpotApi<T>(
    endpoint: string,
    method: 'GET' | 'POST' | 'PATCH' | 'DELETE',
    label: string,
    validator: (value: unknown) => value is T,
    data?: SpotFormData,
    signal?: AbortSignal,
): Promise<T> {
    const headers: Record<string, string> = {
        Accept: 'application/json',
    }

    // 更新系リクエストのCSRF対策
    if (method !== 'GET') {
        headers['X-CSRF-Token'] = await getCsrfToken()
    }

    if (data !== undefined) {
        headers['Content-Type'] = 'application/json'
    }

    let response: Response

    // API通信
    try {
        response = await fetch(endpoint, {
            method,
            credentials: 'include',
            headers,
            cache: 'no-store',
            signal,
            body: data === undefined
                ? undefined
                : JSON.stringify({ spot: data }),
        })
    } catch (error) {
        if (signal?.aborted) {
            throw error
        }

        throw new Error(
            `${label}中に通信エラーが発生しました`,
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
                : `${label}に失敗しました`

        const errors =
            isRecord(responseData) &&
            Array.isArray(responseData.errors)
                ? responseData.errors.filter(isSpotFieldError)
                : []

        throw new SpotApiError(
            message,
            response.status,
            errors,
        )
    }

    // 成功レスポンスの検証
    if (!validator(responseData)) {
        throw new Error(
            `${label}のレスポンス形式が不正です`,
        )
    }

    return responseData
}

// 管理者向けスポット一覧取得
export function getAdminSpots(
    params: SpotSearchParams = {},
    signal?: AbortSignal,
): Promise<SpotListResponse> {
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
        ? `${SPOTS_ENDPOINT}?${query}`
        : SPOTS_ENDPOINT

    return requestSpotApi(
        endpoint,
        'GET',
        'スポット一覧の取得',
        isSpotListResponse,
        undefined,
        signal,
    )
}

// 管理者向けスポット詳細取得
export function getAdminSpot(
    id: number,
    signal?: AbortSignal,
): Promise<SpotDetailResponse> {
    return requestSpotApi(
        `${SPOTS_ENDPOINT}/${id}`,
        'GET',
        'スポット詳細の取得',
        isSpotDetailResponse,
        undefined,
        signal,
    )
}

// スポット新規登録
export function createSpot(
    data: SpotFormData,
): Promise<SpotSaveResponse> {
    return requestSpotApi(
        SPOTS_ENDPOINT,
        'POST',
        'スポットの登録',
        isSpotSaveResponse,
        data,
    )
}

// スポット更新
export function updateSpot(
    id: number,
    data: SpotFormData,
): Promise<SpotSaveResponse> {
    return requestSpotApi(
        `${SPOTS_ENDPOINT}/${id}`,
        'PATCH',
        'スポットの更新',
        isSpotSaveResponse,
        data,
    )
}

// スポット削除
export function deleteSpot(
    id: number,
): Promise<SpotDeleteResponse> {
    return requestSpotApi(
        `${SPOTS_ENDPOINT}/${id}`,
        'DELETE',
        'スポットの削除',
        isSpotDeleteResponse,
    )
}
