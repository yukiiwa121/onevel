import type { HotelEditFormData } from '../types/hotel'


const FIELD_TARGET_IDS: Record<string, string> = {
    'hotel.name': 'hotel-name',
    'hotel.prefecture_id': 'hotel-prefecture',
    'hotel.address': 'hotel-address',
    'hotel.latitude': 'hotel-latitude',
    'hotel.longitude': 'hotel-longitude',
    'hotel.website_url': 'hotel-website-url',
    'hotel.reservation_url': 'hotel-reservation-url',
    'hotel.published': 'hotel-published',
    'hotel.hotel_images': 'hotel-image-section',
    'hotel.hotel_images.base': 'hotel-image-section',
    'hotel.existing_hotel_images': 'hotel-image-section',
    'hotel.existing_hotel_images.base': 'hotel-image-section',
    'hotel.deleted_hotel_image_ids': 'hotel-image-section',
    'hotel.spot_ids': 'hotel-spot-section',
}

// 画像のエラー項目に対応する遷移先を取得
function getImageErrorTargetId(
    clientId: string,
    itemField: string,
): string {
    switch (itemField) {
        case 'is_primary':
            return `image-primary-${clientId}`

        case 'experience_id':
            return `image-experience-${clientId}`

        case 'caption':
            return `image-caption-${clientId}`

        default:
            return `hotel-image-card-${clientId}`
    }
}

export function getHotelErrorTargetId(
    field: string,
    formData: HotelEditFormData,
): string | null {
    if (
        Object.prototype.hasOwnProperty.call(
            FIELD_TARGET_IDS,
            field,
        )
    ) {
        return FIELD_TARGET_IDS[field]
    }

    // 削除予定画像IDの個別エラー
    if (
        field.startsWith('hotel.deleted_hotel_image_ids.')
    ) {
        return 'hotel-image-section'
    }

    const match = /^hotel\.(hotel_experiences|hotel_dog_acceptances|hotel_faqs|hotel_images|existing_hotel_images)\.(\d+)\.(.+)$/.exec(
        field,
    )

    if (!match) {
        return null
    }

    const arrayField = match[1]
    const index = Number(match[2])
    const itemField = match[3]

    if (!Number.isSafeInteger(index) || index < 0) {
        return null
    }

    switch (arrayField) {
        case 'hotel_experiences': {
            const experience =
                formData.hotel_experiences[index]

            if (!experience) {
                return null
            }

            const experienceId = experience.experience_id

            if (itemField === 'description') {
                return `experience-description-${experienceId}`
            }

            if (itemField === 'experience_id') {
                return `experience-card-${experienceId}`
            }

            return null
        }

        case 'hotel_dog_acceptances': {
            const acceptance =
                formData.hotel_dog_acceptances[index]

            if (!acceptance) {
                return null
            }

            if (itemField === 'dog_breed_id') {
                return `dog-acceptance-card-${acceptance.dog_breed_id}`
            }

            return null
        }

        case 'hotel_faqs': {
            const faq = formData.hotel_faqs[index]

            if (!faq) {
                return null
            }

            if (itemField === 'question') {
                return `faq-question-${faq.client_id}`
            }

            if (itemField === 'answer') {
                return `faq-answer-${faq.client_id}`
            }

            return null
        }

        // 新規画像
        case 'hotel_images': {
            const image = formData.hotel_images[index]

            if (!image) {
                return 'hotel-image-section'
            }

            return getImageErrorTargetId(
                image.client_id,
                itemField,
            )
        }

        // 登録済み画像
        case 'existing_hotel_images': {
            const image =
                formData.existing_hotel_images[index]

            if (!image) {
                return 'hotel-image-section'
            }

            return getImageErrorTargetId(
                `existing-${image.id}`,
                itemField,
            )
        }

        default:
            return null
    }
}
