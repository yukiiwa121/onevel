import { useState } from 'react'
import type { HotelFormData } from '../../../types/hotel'
import type { HotelMasterData } from '../../../types/master'
import BasicInfoSection from './BasicInfoSection'
import ExperienceSection from './ExperienceSection'
import DogAcceptanceSection from './DogAcceptanceSection'

type HotelFormProps = {
    masterData: HotelMasterData
    initialValues?: HotelFormData
}

// フォームの初期値
function createInitialFormData(): HotelFormData {
    return {
        name: '',
        prefecture_id: '',
        address: '',
        description: '',
        phone: '',
        latitude: '',
        longitude: '',

        price_summary: '',
        dog_additional_fee: '',
        check_in: '',
        check_out: '',

        dog_stay_conditions: '',

        accepts_small_dogs: false,
        accepts_medium_dogs: false,
        accepts_large_dogs: false,
        accepts_giant_dogs: false,

        facilities: '',
        amenities: '',
        parking_info: '',
        access_info: '',

        dog_facilities: '',
        dog_amenities: '',

        reservation_url: '',
        website_url: '',

        published: false,

        hotel_experiences: [],
        hotel_dog_acceptances: [],
        hotel_faqs: [],
        hotel_images: [],
    }
}

function HotelForm({
    masterData,
    initialValues,
}: HotelFormProps) {
    const [formData, setFormData] =
        useState<HotelFormData>(
            () => initialValues ?? createInitialFormData(),
        )

    // 入力値の更新
    function updateField<K extends keyof HotelFormData>(
        field: K,
        value: HotelFormData[K],
    ) {
        setFormData((prev) => ({
            ...prev,
            [field]: value,
        }))
    }

    return (
        <form
            className="space-y-6"
            onSubmit={(event) => event.preventDefault()}>

            <BasicInfoSection
                formData={formData}
                prefectures={masterData.prefectures}
                onChange={updateField}
            />

            <ExperienceSection
                experiences={masterData.experiences}
                selectedExperiences={formData.hotel_experiences}
                onChange={(experiences) =>
                    updateField(
                        'hotel_experiences',
                        experiences,
                    )
                }
            />

            <DogAcceptanceSection
                formData={formData}
                dogBreeds={masterData.dog_breeds}
                onSizeChange={updateField}
                onBreedChange={(acceptances) =>
                    updateField(
                        'hotel_dog_acceptances',
                        acceptances,
                    )
                }
            />

        </form>
    )
}

export default HotelForm