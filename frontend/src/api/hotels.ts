import { getCsrfToken } from './csrf'
import { buildHotelFormData } from '../utils/hotelFormData'

import type {
    HotelFormData,
    HotelCreateResponse,
    HotelFieldError,
} from '../types/hotel'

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