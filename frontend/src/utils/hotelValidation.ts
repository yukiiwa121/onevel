import type {
    HotelFormData,
    HotelEditFormData,
    HotelFormErrors,
} from '../types/hotel'

import type {
    DogSize,
    HotelMasterData,
} from '../types/master'

import {
    MAX_HOTEL_IMAGES,
    MAX_IMAGE_SIZE,
    ALLOWED_IMAGE_TYPES,
} from './hotelImageValidation'

const MAX_INTEGER = 2147483647

const DOG_SIZE_ACCEPTANCE_ATTRIBUTES: Record<
    DogSize,
    | 'accepts_small_dogs'
    | 'accepts_medium_dogs'
    | 'accepts_large_dogs'
    | 'accepts_giant_dogs'
> = {
    small: 'accepts_small_dogs',
    medium: 'accepts_medium_dogs',
    large: 'accepts_large_dogs',
    giant: 'accepts_giant_dogs',
}

function isBlank(value: string): boolean {
    return value.trim() === ''
}

function isValidCoordinate(
    value: string,
    min: number,
    max: number,
): boolean {
    if (isBlank(value)) return true

    if (
        !/^[+-]?(?:\d+(?:\.\d*)?|\.\d+)(?:[eE][+-]?\d+)?$/
            .test(value.trim())
    ) {
        return false
    }

    const number = Number(value)

    return (
        Number.isFinite(number) &&
        number >= min &&
        number <= max
    )
}

function isValidUrl(value: string): boolean {
    if (isBlank(value)) return true

    if (/[\s\\]/.test(value)) {
        return false
    }

    const hasControlCharacters = Array.from(value).some(
        (character) => {
            const code = character.charCodeAt(0)

            return code <= 31 || code === 127
        },
    )

    if (hasControlCharacters) {
        return false
    }

    if (!/^https?:\/\//i.test(value)) {
        return false
    }

    try {
        const url = new URL(value)

        return (
            (url.protocol === 'http:' ||
                url.protocol === 'https:') &&
            url.hostname !== '' &&
            url.username === '' &&
            url.password === ''
        )
    } catch {
        return false
    }
}

function isValidPositiveInteger(
    value: string,
): boolean {
    if (isBlank(value)) return true

    if (!/^\d+$/.test(value)) return false

    const number = Number(value)

    return (
        Number.isSafeInteger(number) &&
        number >= 1 &&
        number <= MAX_INTEGER
    )
}

export function acceptsAnyDog(
    data: HotelFormData,
    masterData: HotelMasterData,
): boolean {
    const individualAcceptances = new Map(
        data.hotel_dog_acceptances.map(
            (acceptance) => [
                acceptance.dog_breed_id,
                acceptance.accepted,
            ],
        ),
    )

    return masterData.dog_breeds.some((breed) => {
        const breedId = String(breed.id)

        // 犬種別設定を優先
        if (individualAcceptances.has(breedId)) {
            return (
                individualAcceptances.get(breedId) === true
            )
        }

        // 個別設定がない場合はサイズ別設定
        const attribute =
            DOG_SIZE_ACCEPTANCE_ATTRIBUTES[breed.size]

        return data[attribute]
    })
}

export function validateHotelForm(
    data: HotelEditFormData,
    masterData: HotelMasterData,
): HotelFormErrors {
    const errors: HotelFormErrors = {}

    function addError(
        field: string,
        message: string,
    ) {
        if (!errors[field]) {
            errors[field] = []
        }

        errors[field].push(message)
    }

    // 周辺スポット
    if (
        data.spot_ids.some(
            (id) => !Number.isSafeInteger(id) || id <= 0,
        )
    ) {
        addError(
            'hotel.spot_ids',
            '周辺スポットの選択内容が正しくありません',
        )
    }

    if (
        new Set(data.spot_ids).size !== data.spot_ids.length
    ) {
        addError(
            'hotel.spot_ids',
            '周辺スポットが重複しています',
        )
    }

    // 基本情報
    if (isBlank(data.name)) {
        addError(
            'hotel.name',
            '宿名を入力してください',
        )
    }

    if (
        !masterData.prefectures.some(
            (prefecture) =>
                String(prefecture.id) ===
                data.prefecture_id,
        )
    ) {
        addError(
            'hotel.prefecture_id',
            '都道府県を選択してください',
        )
    }

    if (isBlank(data.address)) {
        addError(
            'hotel.address',
            '住所を入力してください',
        )
    }

    // 緯度・経度
    if (
        !isValidCoordinate(
            data.latitude,
            -90,
            90,
        )
    ) {
        addError(
            'hotel.latitude',
            '緯度は-90〜90の数値で入力してください',
        )
    }

    if (
        !isValidCoordinate(
            data.longitude,
            -180,
            180,
        )
    ) {
        addError(
            'hotel.longitude',
            '経度は-180〜180の数値で入力してください',
        )
    }

    // URL
    if (!isValidUrl(data.website_url)) {
        addError(
            'hotel.website_url',
            '有効なHTTPまたはHTTPSのURLを入力してください',
        )
    }

    if (!isValidUrl(data.reservation_url)) {
        addError(
            'hotel.reservation_url',
            '有効なHTTPまたはHTTPSのURLを入力してください',
        )
    }

    // 体験カテゴリー
    const selectedExperienceIds = new Set<string>()

    data.hotel_experiences.forEach(
        (experience, index) => {
            const prefix =
                `hotel.hotel_experiences.${index}`

            const experienceId =
                experience.experience_id

            if (
                !masterData.experiences.some(
                    (item) =>
                        String(item.id) === experienceId,
                )
            ) {
                addError(
                    `${prefix}.experience_id`,
                    '有効な体験カテゴリーを選択してください',
                )
            }

            if (
                selectedExperienceIds.has(experienceId)
            ) {
                addError(
                    `${prefix}.experience_id`,
                    '体験カテゴリーが重複しています',
                )
            }

            selectedExperienceIds.add(experienceId)

            if (isBlank(experience.description)) {
                addError(
                    `${prefix}.description`,
                    '体験カテゴリーの説明を入力してください',
                )
            }
        },
    )

    // 犬種別の受け入れ条件
    const selectedBreedIds = new Set<string>()

    data.hotel_dog_acceptances.forEach(
        (acceptance, index) => {
            const prefix =
                `hotel.hotel_dog_acceptances.${index}`

            const breedId = acceptance.dog_breed_id

            if (
                !masterData.dog_breeds.some(
                    (breed) =>
                        String(breed.id) === breedId,
                )
            ) {
                addError(
                    `${prefix}.dog_breed_id`,
                    '有効な犬種を選択してください',
                )
            }

            if (selectedBreedIds.has(breedId)) {
                addError(
                    `${prefix}.dog_breed_id`,
                    '犬種別設定が重複しています',
                )
            }

            selectedBreedIds.add(breedId)

            if (acceptance.accepted) {
                if (
                    !isValidPositiveInteger(
                        acceptance.max_dogs,
                    )
                ) {
                    addError(
                        `${prefix}.max_dogs`,
                        '頭数制限は1以上2147483647以下の整数で入力してください',
                    )
                }
            } else {
                if (!isBlank(acceptance.max_dogs)) {
                    addError(
                        `${prefix}.max_dogs`,
                        '受け入れ不可の場合は頭数制限を設定できません',
                    )
                }

                if (!isBlank(acceptance.weight_limit)) {
                    addError(
                        `${prefix}.weight_limit`,
                        '受け入れ不可の場合は体重制限を設定できません',
                    )
                }

                if (!isBlank(acceptance.notes)) {
                    addError(
                        `${prefix}.notes`,
                        '受け入れ不可の場合は備考を設定できません',
                    )
                }
            }
        },
    )

    // FAQ
    data.hotel_faqs.forEach((faq, index) => {
        const prefix = `hotel.hotel_faqs.${index}`

        if (isBlank(faq.question)) {
            addError(
                `${prefix}.question`,
                '質問を入力してください',
            )
        }

        if (isBlank(faq.answer)) {
            addError(
                `${prefix}.answer`,
                '回答を入力してください',
            )
        }
    })

        // 宿画像
        const totalImageCount =
            data.hotel_images.length +
            data.existing_hotel_images.length

        if (totalImageCount > MAX_HOTEL_IMAGES) {
            addError(
                'hotel.hotel_images',
                `宿画像は${MAX_HOTEL_IMAGES}枚まで登録できます`,
            )
        }

        const primaryImageCount =
            data.hotel_images.filter(
                (image) => image.is_primary,
            ).length +
            data.existing_hotel_images.filter(
                (image) => image.is_primary,
            ).length

        if (primaryImageCount > 1) {
            addError(
                'hotel.hotel_images',
                'メイン画像は1枚まで設定できます',
            )
        }

    data.hotel_images.forEach((hotelImage, index) => {
        const prefix = `hotel.hotel_images.${index}`

        if (
            !ALLOWED_IMAGE_TYPES.includes(
                hotelImage.image.type,
            )
        ) {
            addError(
                `${prefix}.image`,
                'JPEG・PNG・WebP形式の画像を選択してください',
            )
        }

        if (hotelImage.image.size === 0) {
            addError(
                `${prefix}.image`,
                '空のファイルは登録できません',
            )
        }

        if (hotelImage.image.size > MAX_IMAGE_SIZE) {
            addError(
                `${prefix}.image`,
                '画像の容量は5MB以下にしてください',
            )
        }

        if (
            hotelImage.experience_id !== '' &&
            !selectedExperienceIds.has(
                hotelImage.experience_id,
            )
        ) {
            addError(
                `${prefix}.experience_id`,
                '選択済みの体験カテゴリーを設定してください',
            )
        }
    })

    // 登録済み画像
    data.existing_hotel_images.forEach(
        (hotelImage, index) => {
            const prefix =
                `hotel.existing_hotel_images.${index}`

            if (
                hotelImage.experience_id !== '' &&
                !selectedExperienceIds.has(
                    hotelImage.experience_id,
                )
            ) {
                addError(
                    `${prefix}.experience_id`,
                    '選択済みの体験カテゴリーを設定してください',
                )
            }
        },
    )

    // 公開条件
    if (data.published) {
        if (totalImageCount === 0) {
            addError(
                'hotel.published',
                '公開するには宿画像を1枚以上登録してください',
            )
        }

        if (!acceptsAnyDog(data, masterData)) {
            addError(
                'hotel.published',
                '公開するには受け入れ可能な犬種を設定してください',
            )
        }
    }

    return errors
}