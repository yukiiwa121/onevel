import { useState, useRef } from 'react'
import { useNavigate } from 'react-router'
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
import { createHotel, HotelApiError } from '../../../api/hotels'

import type{
        HotelCreateResponse,
        HotelFieldError,} from '../../../types/hotel'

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

    const [isSubmitting, setIsSubmitting] =
        useState(false)
    
    const [errorMessage, setErrorMessage] =
        useState('')

    const [fieldErrors, setFieldErrors] =
        useState<HotelFieldError[]>([])

    const [createdHotel, setCreatedHotel] =
        useState<HotelCreateResponse | null>(null)

    const submittingRef = useRef(false)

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
        if (submittingRef.current) return

        if (createdHotel !== null) {
            navigate('/admin/dashboard')
            return
        }

        const confirmed = window.confirm(
            '登録キャンセルしますか？\n' +
            '入力した内容は保存されません。',
        )

        if (!confirmed) return

        navigate('/admin/dashboard')
    }

    async function handleSubmit(
        event: FormEvent<HTMLFormElement>,
    ) {
        event.preventDefault()

        //二重送信・画像処理検証中・登録完了後の送信を防止
        if (
            submittingRef.current ||
            isImageValidating ||
            createdHotel !== null
        ) { 
            return
        }

        submittingRef.current = true
        setIsSubmitting(true)
        setErrorMessage('')
        setFieldErrors([])

        try {
            const response = await createHotel(formData)

            setCreatedHotel(response)
        } catch (error) {
            if (error instanceof HotelApiError) {
                setErrorMessage(error.message)
                setFieldErrors(error.errors)

            } else if (error instanceof Error) {
                setErrorMessage(error.message)

            } else {
                setErrorMessage(
                    '宿の登録に失敗しました',
                )
            }
        } finally {
            submittingRef.current = false
            setIsSubmitting(false)
        }
    }

    const selectedExperiences =
        masterData.experiences.filter((experience) =>
            formData.hotel_experiences.some(
                (selected) =>
                    selected.experience_id === String(experience.id),
            ),
        )

    if (createdHotel !== null) {
            return (
                <section
                    className="rounded-xl border border-green-200
                            bg-white p-8 shadow-sm">

                    <h2
                        role="status"
                        className="mb-4 text-center text-2xl
                                font-bold text-green-800">
                        {createdHotel.message}
                    </h2>

                    <p className="mb-6 text-center text-gray-600">
                        宿泊施設の登録が完了しました。
                    </p>

                    <dl className="space-y-4 rounded-lg
                                bg-green-50 p-6">

                        <div>
                            <dt className="text-sm text-gray-600">
                                宿ID
                            </dt>
                            <dd className="font-medium text-gray-800">
                                {createdHotel.hotel.id}
                            </dd>
                        </div>

                        <div>
                            <dt className="text-sm text-gray-600">
                                宿名
                            </dt>
                            <dd className="font-medium text-gray-800">
                                {createdHotel.hotel.name}
                            </dd>
                        </div>

                        <div>
                            <dt className="text-sm text-gray-600">
                                公開状態
                            </dt>
                            <dd className="font-medium text-gray-800">
                                {createdHotel.hotel.published
                                    ? '公開'
                                    : '非公開'}
                            </dd>
                        </div>

                    </dl>

                    <div className="mt-8 flex justify-center">
                        <button
                            type="button"
                            onClick={handleCancel}
                            className="rounded-lg bg-green-700
                                    px-8 py-3 font-medium
                                    text-white hover:bg-green-800">
                            ダッシュボードへ戻る
                        </button>
                    </div>

                </section>
            )
        }

    return (
        <form
            className="space-y-6"
            onSubmit={handleSubmit}>

            <fieldset
                disabled={isSubmitting || isImageValidating}
                className="min-w-0 space-y-6">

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

            </fieldset>

            {errorMessage && (
                <section
                    role="alert"
                    className="rounded-xl border border-red-200
                            bg-red-50 p-6">

                    <h2 className="mb-2 font-bold text-red-800">
                        宿の登録エラー
                    </h2>

                    <p className="text-sm text-red-700">
                        {errorMessage}
                    </p>

                    {fieldErrors.length > 0 && (
                        <ul className="mt-3 list-disc
                                    space-y-1 pl-5
                                    text-sm text-red-700">

                            {fieldErrors.map((error, index) => (
                                <li key={`${error.field}-${index}`}>
                                    {error.message}
                                </li>
                            ))}

                        </ul>
                    )}

                </section>
            )}

            <HotelFormActions
                published={formData.published}
                isImageValidating={isImageValidating}
                isSubmitting={isSubmitting}
                onCancel={handleCancel}
            />

        </form>
    )
}

export default HotelForm