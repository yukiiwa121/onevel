export const MAX_HOTEL_IMAGES = 10
export const MAX_IMAGE_SIZE = 5 * 1024 * 1024
export const MAX_IMAGE_PIXELS = 40_000_000

export const ALLOWED_IMAGE_TYPES = [
    'image/jpeg',
    'image/png',
    'image/webp',
]

export const IMAGE_ACCEPT =
    ALLOWED_IMAGE_TYPES.join(',')

// 画像の読み込み・画素数確認
async function validateImageDimensions(
    file: File,
): Promise<string | null> {
    const objectUrl = URL.createObjectURL(file)

    try {
        const image = new Image()

        image.src = objectUrl

        await image.decode()

        const width = image.naturalWidth
        const height = image.naturalHeight

        if (width <= 0 || height <= 0) {
            return '画像のサイズが不正です'
        }

        if (width * height > MAX_IMAGE_PIXELS) {
            return '画像は4,000万画素以下にしてください'
        }

        return null
    } catch {
        return '画像を正常に読み込めませんでした'
    } finally {
        URL.revokeObjectURL(objectUrl)
    }
}

// 画像ファイルの検証
export async function validateHotelImage(
    file: File,
): Promise<string | null> {
    if (!ALLOWED_IMAGE_TYPES.includes(file.type)) {
        return 'JPEG・PNG・WebP形式の画像を選択してください'
    }

    if (file.size === 0) {
        return '空のファイルは登録できません'
    }

    if (file.size > MAX_IMAGE_SIZE) {
        return '画像の容量は5MB以下にしてください'
    }

    return validateImageDimensions(file)
}