import type {
    HotelImageDetail,
    PublicHotelExperienceDetail,
} from '../types/hotel'

// 検索条件に応じた宿画像の表示順を取得
export function orderHotelImages(
    images: HotelImageDetail[],
    experiences: PublicHotelExperienceDetail[],
    selectedExperienceSlugs: string[],
): HotelImageDetail[] {
    // 選択された体験カテゴリーのIDを取得
    const selectedExperienceIds = new Set(
        experiences
            .filter((experience) =>
                selectedExperienceSlugs.includes(
                    experience.slug,
                ),
            )
            .map((experience) => experience.experience_id),
    )

    // 元の配列を変更せず、基本の表示順に並べる
    const sortedImages = [...images].sort(
        (a, b) =>
            a.sort_order - b.sort_order ||
            a.id - b.id,
    )

    const primaryImages: HotelImageDetail[] = []
    const matchedImages: HotelImageDetail[] = []
    const otherImages: HotelImageDetail[] = []

    const seenIds = new Set<number>()

    for (const image of sortedImages) {
        // 同じ画像IDの重複表示を防止
        if (seenIds.has(image.id)) continue

        seenIds.add(image.id)

        // トップ画像を最優先
        if (image.is_primary) {
            primaryImages.push(image)
            continue
        }

        // 検索カテゴリーに一致する画像
        if (
            image.experience_id !== null &&
            selectedExperienceIds.has(image.experience_id)
        ) {
            matchedImages.push(image)
            continue
        }

        // その他の画像
        otherImages.push(image)
    }

    return [
        ...primaryImages,
        ...matchedImages,
        ...otherImages,
    ]
}