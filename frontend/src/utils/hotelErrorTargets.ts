import type { HotelFormData } from '../types/hotel'

const FIELD_TARGET_IDS: Record<string, string> = {
    'hotel.name': 'hotel-name',
    'hotel.prefecture_id': 'hotel-prefecture',
    'hotel.address': 'hotel-address',
    'hotel.latitude': 'hotel-latitude',
    'hotel.longitude': 'hotel-longitude',
    'hotel.website_url': 'hotel-website-url',
    'hotel.reservation_url': 'hotel-reservation-url',
    'hotel.published': 'hotel-published',
}

export function getHotelErrorTargetId(
    field: string,
    formData: HotelFormData,
): string | null {
    if (
        Object.prototype.hasOwnProperty.call(
            FIELD_TARGET_IDS,
            field,
        )
    ) {
        return FIELD_TARGET_IDS[field]
    }

    const match = /^hotel\.(hotel_experiences|hotel_dog_acceptances|hotel_faqs)\.(\d+)\.(.+)$/.exec(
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

        default:
            return null
    }
}