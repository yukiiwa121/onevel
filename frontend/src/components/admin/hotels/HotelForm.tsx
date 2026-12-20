import { useState } from 'react'
import {useNavigate } from 'react-router'
import type { FormEvent } from 'react'
import type { HotelFormData, HotelExperienceFormData, HotelImageFormData, } from '../../../types/hotel'
import type { HotelMasterData } from '../../../types/master'
import BasicInfoSection from './BasicInfoSection'
import ExperienceSection from './ExperienceSection'
import DogAcceptanceSection from './DogAcceptanceSection'
import DogStaySection from './DogStaySection'
import RoomPriceSection from './RoomPriceSection'
import DogFacilitiesSection from './DogFacilitiesSection'
import FacilitiesSection from './FacilitiesSection'
import FaqSection from './FaqSection'
import HotelImageSection from './HotelImageSection'
import PublishSection from './PublishSection'
import HotelFormActions from './HotelFormActions'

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

    const navigate = useNavigate()

    const [isImageValidating, setIsImageValidating] =
        useState(false)

    const [submitMessage, setSubmitMessage] =
        useState('')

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

    // 体験カテゴリーと画像の関連付けを更新
    function updateExperiences(
        experiences: HotelExperienceFormData[],
    ) {
        const selectedIds = new Set(
            experiences.map(
                (experience) => experience.experience_id,
            ),
        )

        setFormData((prev) => ({
            ...prev,
            hotel_experiences: experiences,

            hotel_images: prev.hotel_images.map((image) => ({
                ...image,
                experience_id:
                    selectedIds.has(image.experience_id)
                    ? image.experience_id
                    : '',
            })),
        }))
    }

    //画像更新時にも関連カテゴリーを確認
    function updateImages(
        images: HotelImageFormData[],
    ) {
        setFormData((prev) => {
            const selectedIds = new Set(
                prev.hotel_experiences.map(
                    (experience) => experience.experience_id,
                ),
            )

            return {
                ...prev,
                hotel_images: images.map((image) => ({
                    ...image,
                    experience_id:
                        selectedIds.has(image.experience_id)
                        ? image.experience_id
                        : '',
                })),
            }
        })
    }

    // キャンセル処理
    function handleCancel() {
        const confirmed = window.confirm(
            '登録キャンセルしますか？\n' +
            '入力した内容は保存されません。',
        )

        if (!confirmed) return

        navigate('/admin/dashboard')
    }

    function handleSubmit(
        event: FormEvent<HTMLFormElement>,
    ) {
        event.preventDefault()

        if (isImageValidating) return

        setSubmitMessage(
            '入力内容を確認しました。' +
            '宿登録APIとの連携は次工程'
        )
    }

    const selectedExperiences =
        masterData.experiences.filter((experience) =>
            formData.hotel_experiences.some(
                (selected) =>
                    selected.experience_id === String(experience.id),
            ),
        )

    return (
        <form
            className="space-y-6"
            onSubmit={handleSubmit}>

            <BasicInfoSection
                formData={formData}
                prefectures={masterData.prefectures}
                onChange={updateField}
            />

            <ExperienceSection
                experiences={masterData.experiences}
                selectedExperiences={formData.hotel_experiences}
                onChange={updateExperiences}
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

            <DogStaySection
                formData={formData}
                onChange={updateField}
            />

            <RoomPriceSection
                formData={formData}
                onChange={updateField}
            />

            <DogFacilitiesSection
                formData={formData}
                onChange={updateField}
            />

            <FacilitiesSection
                formData={formData}
                onChange={updateField}
            />

            <FaqSection
                faqs={formData.hotel_faqs}
                onChange={(faqs) =>
                    updateField('hotel_faqs', faqs)
                }
            />

            <HotelImageSection
                images={formData.hotel_images}
                experiences={selectedExperiences}
                onChange={updateImages}
                isValidating={isImageValidating}
                onValidatingChange={setIsImageValidating}
            />

            <PublishSection
                published={formData.published}
                onChange={(published) => 
                    updateField('published', published)
                }
            />

            {submitMessage && (
                <p
                    role="status"
                    className="rounded-lg border border-green-200 
                               bg-green-50 p-4 text-sm text-green-800">
                            {submitMessage}
                </p>
            )}

            <HotelFormActions
                published={formData.published}
                isImageValidating={isImageValidating}
                isSubmitting={false}
                onCancel={handleCancel}
            />

        </form>
    )
}

export default HotelForm