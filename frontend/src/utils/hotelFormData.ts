import type { HotelFormData, HotelEditFormData, HotelDetail, } from '../types/hotel'

export function buildHotelFormData(
    data: HotelFormData,
): FormData {
    const formData = new FormData()

    // 基本情報
    formData.append('hotel[name]', data.name.trim())
    formData.append(
        'hotel[prefecture_id]',
        data.prefecture_id,
    )
    formData.append('hotel[address]', data.address.trim())
    formData.append('hotel[description]', data.description)
    formData.append('hotel[phone]', data.phone)

    // 緯度・経度
    if (data.latitude.trim() !== '') {
        formData.append('hotel[latitude]', data.latitude)
    }

    if (data.longitude.trim() !== '') {
        formData.append('hotel[longitude]', data.longitude)
    }

    // URL
    formData.append('hotel[website_url]', data.website_url)
    formData.append(
        'hotel[reservation_url]',
        data.reservation_url,
    )

    // サイズ別の受け入れ可否
    formData.append(
        'hotel[accepts_small_dogs]',
        String(data.accepts_small_dogs),
    )
    formData.append(
        'hotel[accepts_medium_dogs]',
        String(data.accepts_medium_dogs),
    )
    formData.append(
        'hotel[accepts_large_dogs]',
        String(data.accepts_large_dogs),
    )
    formData.append(
        'hotel[accepts_giant_dogs]',
        String(data.accepts_giant_dogs),
    )

    // 愛犬の宿泊条件
    formData.append(
        'hotel[dog_stay_conditions]',
        data.dog_stay_conditions,
    )

    // 客室・料金
    formData.append(
        'hotel[price_summary]',
        data.price_summary,
    )
    formData.append(
        'hotel[dog_additional_fee]',
        data.dog_additional_fee,
    )
    formData.append('hotel[check_in]', data.check_in)
    formData.append('hotel[check_out]', data.check_out)

    // 愛犬用設備・アメニティ
    formData.append(
        'hotel[dog_facilities]',
        data.dog_facilities,
    )
    formData.append(
        'hotel[dog_amenities]',
        data.dog_amenities,
    )

    // 宿の設備・基本情報
    formData.append('hotel[facilities]', data.facilities)
    formData.append('hotel[amenities]', data.amenities)
    formData.append('hotel[parking_info]', data.parking_info)
    formData.append('hotel[access_info]', data.access_info)

    // 公開設定
    formData.append(
        'hotel[published]',
        String(data.published),
    )

    // 周辺スポット
    if (data.spot_ids.length === 0) {
        formData.append('hotel[spot_ids]', '')
    } else {
        data.spot_ids.forEach((spotId) => {
            formData.append(
                'hotel[spot_ids][]',
                String(spotId),
            )
        })
    }

    // 体験カテゴリー
    data.hotel_experiences.forEach((experience, index) => {
        const prefix = `hotel[hotel_experiences][${index}]`

        formData.append(
            `${prefix}[experience_id]`,
            experience.experience_id,
        )
        formData.append(
            `${prefix}[description]`,
            experience.description.trim(),
        )
    })

    // 犬種別の受け入れ条件
    data.hotel_dog_acceptances.forEach((acceptance, index) => {
        const prefix =
            `hotel[hotel_dog_acceptances][${index}]`

        formData.append(
            `${prefix}[dog_breed_id]`,
            acceptance.dog_breed_id,
        )
        formData.append(
            `${prefix}[accepted]`,
            String(acceptance.accepted),
        )

        // 受け入れ可能な場合のみ個別条件を送信
        if (acceptance.accepted) {
            if (acceptance.max_dogs.trim() !== '') {
                formData.append(
                    `${prefix}[max_dogs]`,
                    acceptance.max_dogs,
                )
            }

            if (acceptance.weight_limit.trim() !== '') {
                formData.append(
                    `${prefix}[weight_limit]`,
                    acceptance.weight_limit,
                )
            }

            if (acceptance.notes.trim() !== '') {
                formData.append(
                    `${prefix}[notes]`,
                    acceptance.notes,
                )
            }
        }
    })

    // FAQ
    data.hotel_faqs.forEach((faq, index) => {
        const prefix = `hotel[hotel_faqs][${index}]`

        formData.append(
            `${prefix}[question]`,
            faq.question.trim(),
        )
        formData.append(
            `${prefix}[answer]`,
            faq.answer.trim(),
        )
        formData.append(
            `${prefix}[sort_order]`,
            String(index + 1),
        )
    })

    // 宿画像
    data.hotel_images.forEach((hotelImage, index) => {
        const prefix = `hotel[hotel_images][${index}]`

        formData.append(
            `${prefix}[image]`,
            hotelImage.image,
        )

        if (hotelImage.experience_id !== '') {
            formData.append(
                `${prefix}[experience_id]`,
                hotelImage.experience_id,
            )
        }

        formData.append(
            `${prefix}[caption]`,
            hotelImage.caption,
        )
        formData.append(
            `${prefix}[sort_order]`,
            String(index + 1),
        )
        formData.append(
            `${prefix}[is_primary]`,
            String(hotelImage.is_primary),
        )
    })

    return formData
}

// 宿編集用のFormDataを生成
export function buildHotelEditFormData(
    data: HotelEditFormData,
 ): FormData {
    // 新規宿登録用の変換処理を再利用
    const formData = buildHotelFormData(data)

    // 緯度・経度
    // 空欄の場合も送信して既存の値を削除できるようにする
    formData.set(
        'hotel[latitude]',
        data.latitude.trim(),
    )
    formData.set(
        'hotel[longitude]',
        data.longitude.trim(),
    )

    // 体験カテゴリーの全件解除
    if (data.hotel_experiences.length === 0) {
        formData.append(
            'hotel[hotel_experiences]',
            '',
        )
    }

    // 犬種別受け入れ条件の全件削除
    if (data.hotel_dog_acceptances.length === 0) {
        formData.append(
            'hotel[hotel_dog_acceptances]',
            '',
        )
    }

    // FAQの全件削除
    if (data.hotel_faqs.length === 0) {
        formData.append(
            'hotel[hotel_faqs]',
            '',
        )
    }

    // 新規画像の表示順を上書き
    data.hotel_images.forEach((hotelImage, index) => {
        const prefix = `hotel[hotel_images][${index}]`

        formData.set(
            `${prefix}[sort_order]`,
            String(hotelImage.sort_order),
        )
    })

    // 登録済み画像の編集情報
    data.existing_hotel_images.forEach((hotelImage, index) => {
        const prefix =
            `hotel[existing_hotel_images][${index}]`

        formData.append(
            `${prefix}[id]`,
            String(hotelImage.id),
        )
        formData.append(
            `${prefix}[experience_id]`,
            hotelImage.experience_id,
        )
        formData.append(
            `${prefix}[caption]`,
            hotelImage.caption,
        )
        formData.append(
            `${prefix}[sort_order]`,
            String(hotelImage.sort_order),
        )
        formData.append(
            `${prefix}[is_primary]`,
            String(hotelImage.is_primary),
        )
    })

    // 削除対象の登録済み画像ID
    data.deleted_hotel_image_ids.forEach((id) => {
        formData.append(
            'hotel[deleted_hotel_image_ids][]',
            String(id),
        )
    })

    return formData
}

// 宿詳細情報を編集フォームの初期値に変換
export function convertHotelDetailToFormData(
    hotel: HotelDetail,
): HotelEditFormData {
    return {
        spot_ids: [...hotel.spot_ids],
        // 基本情報
        name: hotel.name,
        prefecture_id: String(hotel.prefecture_id),
        address: hotel.address,
        description: hotel.description ?? '',
        phone: hotel.phone ?? '',
        latitude: hotel.latitude ?? '',
        longitude: hotel.longitude ?? '',

        // 客室と料金
        price_summary: hotel.price_summary ?? '',
        dog_additional_fee: hotel.dog_additional_fee ?? '',
        check_in: hotel.check_in ?? '',
        check_out: hotel.check_out ?? '',

        // 愛犬の宿泊条件
        dog_stay_conditions: hotel.dog_stay_conditions ?? '',

        // サイズ別受け入れ条件
        accepts_small_dogs: hotel.accepts_small_dogs,
        accepts_medium_dogs: hotel.accepts_medium_dogs,
        accepts_large_dogs: hotel.accepts_large_dogs,
        accepts_giant_dogs: hotel.accepts_giant_dogs,

        // 人用設備・基本情報
        facilities: hotel.facilities ?? '',
        amenities: hotel.amenities ?? '',
        parking_info: hotel.parking_info ?? '',
        access_info: hotel.access_info ?? '',

        // 愛犬用設備・アメニティ
        dog_facilities: hotel.dog_facilities ?? '',
        dog_amenities: hotel.dog_amenities ?? '',

        // 外部リンク
        reservation_url: hotel.reservation_url ?? '',
        website_url: hotel.website_url ?? '',

        // 公開設定
        published: hotel.published,

        // 体験カテゴリー
        hotel_experiences: hotel.hotel_experiences.map(
            (experience) => ({
                experience_id: String(experience.experience_id),
                description: experience.description,
            }),
        ),

        // 犬種別受け入れ条件
        hotel_dog_acceptances: hotel.hotel_dog_acceptances.map(
            (acceptance) => ({
                dog_breed_id: String(acceptance.dog_breed_id),
                accepted: acceptance.accepted,
                max_dogs: acceptance.max_dogs === null
                    ? ''
                    : String(acceptance.max_dogs),
                weight_limit: acceptance.weight_limit ?? '',
                notes: acceptance.notes ?? '',
            }),
        ),

        // FAQ
        hotel_faqs: hotel.hotel_faqs.map(
            (faq) => ({
                client_id: `existing-${faq.id}`,
                question: faq.question,
                answer: faq.answer,
                sort_order: faq.sort_order,
            }),
        ),

        // 新規追加画像
        hotel_images: [],

        // 登録済み画像
        existing_hotel_images: hotel.hotel_images.map(
            (image) => ({
                id: image.id,
                image_url: image.image_url,
                experience_id: image.experience_id === null
                    ? ''
                    : String(image.experience_id),
                caption: image.caption ?? '',
                sort_order: image.sort_order,
                is_primary: image.is_primary,
            }),
        ),

        // 削除対象画像ID
        deleted_hotel_image_ids: [],
    }
}