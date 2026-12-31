import type {
    Region,
    DogSize,
    Prefecture,
    Experience,
    ExperienceWithHotelCount,
    DogBreed,
    HotelMasterData,
    SpotCategory,
    SpotMasterData,
} from '../types/master'

// 地方区分
const REGIONS: readonly Region[] = [
    'hokkaido',
    'tohoku',
    'kanto',
    'chubu',
    'kinki',
    'chugoku',
    'shikoku',
    'kyusyu_okinawa',
]

// 犬のサイズ区分
const DOG_SIZES: readonly DogSize[] = [
    'small',
    'medium',
    'large',
    'giant',
]

// マスターデータ取得APIのエラー
export class MasterApiError extends Error {
    readonly status: number

    constructor(message: string, status: number) {
        super(message)
        this.name = 'MasterApiError'
        this.status = status
    }
}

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

// 空でない文字列の検証
function isNonEmptyString(
    value: unknown,
): value is string {
    return (
        typeof value === 'string' &&
        value.trim().length > 0
    )
}

// 地方区分の検証
function isRegion(value: unknown): value is Region {
    return (
        typeof value === 'string' &&
        REGIONS.some((region) => region === value)
    )
}

// 犬のサイズ区分の検証
function isDogSize(value: unknown): value is DogSize {
    return (
        typeof value === 'string' &&
        DOG_SIZES.some((size) => size === value)
    )
}

// 都道府県データの検証
function isPrefecture(
    value: unknown,
): value is Prefecture {
    return (
        isRecord(value) &&
        isValidId(value.id) &&
        isNonEmptyString(value.name) &&
        isRegion(value.region)
    )
}

// 体験カテゴリーデータの検証
function isExperience(
    value: unknown,
): value is Experience {
    return (
        isRecord(value) &&
        isValidId(value.id) &&
        isNonEmptyString(value.name) &&
        isNonEmptyString(value.slug) &&
        /^[a-z0-9]+(?:-[a-z0-9]+)*$/.test(value.slug)
    )
}

// 宿件数付き体験カテゴリーデータの検証
function isExperienceWithHotelCount(
    value: unknown,
): value is ExperienceWithHotelCount {
    return (
        isRecord(value) &&
        typeof value.hotel_count === 'number' &&
        Number.isSafeInteger(value.hotel_count) &&
        value.hotel_count >= 0 &&
        isExperience(value)
    )
}

// 犬種データの検証
function isDogBreed(
    value: unknown,
): value is DogBreed {
    return (
        isRecord(value) &&
        isValidId(value.id) &&
        isNonEmptyString(value.name) &&
        isDogSize(value.size)
    )
}

// スポットカテゴリーデータの検証
function isSpotCategory(
    value: unknown,
): value is SpotCategory {
    return (
        isRecord(value) &&
        isValidId(value.id) &&
        isNonEmptyString(value.name) &&
        isNonEmptyString(value.slug) &&
        /^[a-z0-9]+(?:_[a-z0-9]+)*$/.test(value.slug) &&
        isNonEmptyString(value.icon) &&
        typeof value.color === 'string' &&
        /^#[0-9a-fA-F]{6}$/.test(value.color) &&
        typeof value.sort_order === 'number' &&
        Number.isSafeInteger(value.sort_order) &&
        value.sort_order >= 0
    )
}

// マスターデータ取得の共通処理
async function fetchMasterData<T>(
    endpoint: string,
    responseKey: string,
    label: string,
    validator: (value: unknown) => value is T,
    signal?: AbortSignal,
): Promise<T[]> {
    let response: Response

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
            `${label}の取得中に通信エラーが発生しました`,
            { cause: error },
        )
    }

    // HTTPエラー
    if (!response.ok) {
        const data: unknown = await response
            .json()
            .catch(() => null)

        const message =
            isRecord(data) &&
            isNonEmptyString(data.error)
                ? data.error
                : `${label}の取得に失敗しました`

        throw new MasterApiError(
            message,
            response.status,
        )
    }

    // JSONレスポンスの取得
    let data: unknown

    try {
        data = await response.json()
    } catch (error) {
        if (signal?.aborted) {
            throw error
        }

        throw new Error(
            `${label}のレスポンス形式が不正です`,
            { cause: error },
        )
    }

    // レスポンス全体の検証
    if (!isRecord(data)) {
        throw new Error(
            `${label}のレスポンス形式が不正です`,
        )
    }

    const items = data[responseKey]

    // 配列および各データの検証
    if (
        !Array.isArray(items) ||
        !items.every(validator)
    ) {
        throw new Error(
            `${label}のデータ形式が不正です`,
        )
    }

    return items
}

// 都道府県一覧の取得
export function getPrefectures(
    signal?: AbortSignal,
): Promise<Prefecture[]> {
    return fetchMasterData(
        '/api/v1/prefectures',
        'prefectures',
        '都道府県',
        isPrefecture,
        signal,
    )
}

// 体験カテゴリー一覧の取得
export function getExperiences(
    signal?: AbortSignal,
): Promise<ExperienceWithHotelCount[]> {
    return fetchMasterData(
        '/api/v1/experiences',
        'experiences',
        '体験カテゴリー',
        isExperienceWithHotelCount,
        signal,
    )
}

// 犬種一覧の取得
export function getDogBreeds(
    signal?: AbortSignal,
): Promise<DogBreed[]> {
    return fetchMasterData(
        '/api/v1/dog_breeds',
        'dog_breeds',
        '犬種',
        isDogBreed,
        signal,
    )
}

// 宿登録に必要なマスターデータの一括取得
export async function getHotelMasterData(
    signal?: AbortSignal,
): Promise<HotelMasterData> {
    const [
        prefectures,
        experiences,
        dog_breeds,
    ] = await Promise.all([
        getPrefectures(signal),
        getExperiences(signal),
        getDogBreeds(signal),
    ])

    return {
        prefectures,
        experiences,
        dog_breeds,
    }
}

// スポットカテゴリー一覧の取得
export function getSpotCategories(
    signal?: AbortSignal,
): Promise<SpotCategory[]> {
    return fetchMasterData(
        '/api/v1/spot_categories',
        'spot_categories',
        'スポットカテゴリー',
        isSpotCategory,
        signal,
    )
}

// スポット登録に必要なマスターデータの一括取得
export async function getSpotMasterData(
    signal?: AbortSignal,
): Promise<SpotMasterData> {
    const [
        prefectures,
        experiences,
        spot_categories,
    ] = await Promise.all([
        getPrefectures(signal),
        getExperiences(signal),
        getSpotCategories(signal),
    ])

    return {
        prefectures,
        experiences,
        spot_categories,
    }
}
