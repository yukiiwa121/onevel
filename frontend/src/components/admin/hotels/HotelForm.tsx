import { useState, useRef, useEffect } from 'react'
import { useNavigate } from 'react-router'
import type { FormEvent } from 'react'
import type {
                HotelFormData, HotelExperienceFormData, HotelImageFormData, HotelDogAcceptanceFormData,
                HotelFaqFormData, HotelEditFormData, HotelFormMode,
                ExistingHotelImageFormData, HotelImageItem, } from '../../../types/hotel'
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
import { createHotel, updateHotel, HotelApiError } from '../../../api/hotels'
import { validateHotelForm } from '../../../utils/hotelValidation'
import { convertHotelApiErrors, mergeHotelFormErrors, clearHotelFormErrors, remapHotelArrayErrors, } from'../../../utils/hotelErrors'
import { getHotelErrorTargetId } from '../../../utils/hotelErrorTargets'

import type{
        HotelCreateResponse,
        HotelFormErrors, } from '../../../types/hotel'
import SpotSection from './SpotSection'

type HotelFormProps = {
    masterData: HotelMasterData
} & (
    | {
        mode: Extract<HotelFormMode, 'create'>
        initialValues?: never
        hotelId?: never
    }
    | {
        mode: Extract<HotelFormMode, 'edit'>
        initialValues: HotelEditFormData
        hotelId: number
    }
)

// フォームの初期値
function createInitialFormData(): HotelEditFormData {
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

        spot_ids: [],
        hotel_experiences: [],
        hotel_dog_acceptances: [],
        hotel_faqs: [],
        hotel_images: [],
        existing_hotel_images: [],
        deleted_hotel_image_ids: [],
    }
}

function HotelForm({
    masterData,
    initialValues,
    mode,
    hotelId,
}: HotelFormProps) {
    const [formData, setFormData] =
        useState<HotelEditFormData>(
            () => initialValues ?? createInitialFormData(),
        )

    const navigate = useNavigate()

    const actionLabel = mode === 'edit' ? '更新' : '登録'

    const returnPath = mode === 'edit'
        ? `/admin/hotels/${hotelId}`
        : '/admin/dashboard'

    const returnLabel = mode === 'edit'
        ? '宿詳細画面へ戻る'
        : 'ダッシュボードへ戻る'

    const [isImageValidating, setIsImageValidating] =
        useState(false)

    const [isSubmitting, setIsSubmitting] =
        useState(false)
    
    const [errorMessage, setErrorMessage] =
        useState('')

    const [serverErrors, setServerErrors] =
        useState<HotelFormErrors>({})

    const [savedHotel, setSavedHotel] =
        useState<HotelCreateResponse | null>(null)

    const submittingRef = useRef(false)

    const [validationErrors, setValidationErrors] =
        useState<HotelFormErrors>({})
    
    // フロントエンドとRails APIのエラーを統合
    const displayErrors = mergeHotelFormErrors(
        validationErrors,
        serverErrors,
    )

    const hasDisplayErrors =
        Object.keys(displayErrors).length > 0

    const hasFormErrors =
        hasDisplayErrors || errorMessage !== ''

    const validationErrorRef = useRef<HTMLElement>(null)

    const [errorScrollCount, setErrorScrollCount] =
        useState(0)

    useEffect(() => {
        if (errorScrollCount === 0) {
            return
        }

        validationErrorRef.current?.scrollIntoView({
            behavior: 'smooth',
            block: 'start',
        })
    }, [errorScrollCount])

    // 入力値の更新
    function updateField<K extends keyof HotelFormData>(
        field: K,
        value: HotelFormData[K],
    ) {
        // 入力値が変わっていない場合は更新しない
        if (Object.is(formData[field], value)) {
            return
        }

        const nextFormData = {
            ...formData,
            [field]: value,
        }

        setFormData(nextFormData)

        // フロントエンドのエラーを再検証
        setValidationErrors((prev) => {
            if (Object.keys(prev).length === 0) {
                return prev
            }

            const nextErrors = validateHotelForm(
                nextFormData,
                masterData,
            )

            const remainingErrors: HotelFormErrors = {}

            Object.keys(prev).forEach((key) => {
                if (nextErrors[key]?.length > 0) {
                    remainingErrors[key] = nextErrors[key]
                }
            })

            return remainingErrors
        })

        // 変更した項目のAPIエラーを解除
        const fieldsToClear = [
            `hotel.${field}`,
        ]

        // サイズ別受け入れ条件の変更は公開条件にも影響する
        if (
            field === 'accepts_small_dogs' ||
            field === 'accepts_medium_dogs' ||
            field === 'accepts_large_dogs' ||
            field === 'accepts_giant_dogs'
        ) {
            fieldsToClear.push('hotel.published')
        }

        setServerErrors((prev) => {
            if (Object.keys(prev).length === 0) {
                return prev
            }

            return clearHotelFormErrors(
                prev,
                fieldsToClear,
            )
        })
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

        const nextFormData: HotelEditFormData = {
            ...formData,

            hotel_experiences: experiences,

            // 選択解除されたカテゴリーと新規画像の関連付けを解除
            hotel_images: formData.hotel_images.map(
                (image) => ({
                    ...image,
                    experience_id: selectedIds.has(
                        image.experience_id,
                    )
                        ? image.experience_id
                        : '',
                }),
            ),

            // 選択解除されたカテゴリーと登録済み画像の関連付けを解除
            existing_hotel_images:
                formData.existing_hotel_images.map(
                    (image) => ({
                        ...image,
                        experience_id: selectedIds.has(
                            image.experience_id,
                        )
                            ? image.experience_id
                            : '',
                    }),
                ),
        }
        setFormData(nextFormData)

        // フロントエンドのエラーを再検証
        setValidationErrors((prev) => {
            if (Object.keys(prev).length === 0) {
                return prev
            }

            const nextErrors = validateHotelForm(
                nextFormData,
                masterData,
            )

            const remainingErrors: HotelFormErrors = {}

            // 体験カテゴリー以外のエラーを再検証
            Object.keys(prev).forEach((key) => {
                if (
                    !key.startsWith(
                        'hotel.hotel_experiences.',
                    ) &&
                    nextErrors[key]?.length > 0
                ) {
                    remainingErrors[key] = nextErrors[key]
                }
            })

            // 体験カテゴリーのエラーを新しいインデックスに移動
            experiences.forEach(
                (experience, newIndex) => {
                    const oldIndex =
                        formData.hotel_experiences.findIndex(
                            (item) =>
                                item.experience_id ===
                                experience.experience_id,
                        )

                    if (oldIndex === -1) {
                        return
                    }

                    const oldPrefix =
                        `hotel.hotel_experiences.${oldIndex}.`

                    const newPrefix =
                        `hotel.hotel_experiences.${newIndex}.`

                    Object.keys(prev).forEach((key) => {
                        if (!key.startsWith(oldPrefix)) {
                            return
                        }

                        const field = key.slice(
                            oldPrefix.length,
                        )

                        const newKey =
                            `${newPrefix}${field}`

                        if (nextErrors[newKey]?.length > 0) {
                            remainingErrors[newKey] =
                                nextErrors[newKey]
                        }
                    })
                },
            )

            return remainingErrors
        })

        // APIエラーの解除・インデックス更新
        setServerErrors((prev) => {
            if (Object.keys(prev).length === 0) {
                return prev
            }

            // 体験カテゴリーのAPIエラーを更新
            let remainingErrors = remapHotelArrayErrors(
                prev,
                'hotel.hotel_experiences',
                formData.hotel_experiences,
                nextFormData.hotel_experiences,
                (experience) => experience.experience_id,
            )

            // 宿画像のカテゴリー関連エラーを更新
            remainingErrors = remapHotelArrayErrors(
                remainingErrors,
                'hotel.hotel_images',
                formData.hotel_images,
                nextFormData.hotel_images,
                (image) => image.client_id,
            )

            // 登録済み画像のカテゴリー関連エラーを更新
            remainingErrors = remapHotelArrayErrors(
                remainingErrors,
                'hotel.existing_hotel_images',
                formData.existing_hotel_images,
                nextFormData.existing_hotel_images,
                (image) => String(image.id),
            )

            // カテゴリーの選択状態が変化したか確認
            const hasSelectionChanged =
                formData.hotel_experiences.length !==
                    nextFormData.hotel_experiences.length ||
                formData.hotel_experiences.some(
                    (experience) =>
                        !selectedIds.has(
                            experience.experience_id,
                        ),
                )

            // 配列全体のAPIエラーを解除
            if (hasSelectionChanged) {
                remainingErrors = clearHotelFormErrors(
                    remainingErrors,
                    ['hotel.hotel_experiences'],
                )
            }

            return remainingErrors
        })
    }

    // FAQの更新
    function updateFaqs(
        faqs: HotelFaqFormData[],
    ) {
        const nextFormData: HotelEditFormData = {
            ...formData,
            hotel_faqs: faqs,
        }

        setFormData(nextFormData)

        // フロントエンドのエラーを再検証
        setValidationErrors((prev) => {
            if (Object.keys(prev).length === 0) {
                return prev
            }

            const nextErrors = validateHotelForm(
                nextFormData,
                masterData,
            )

            const remainingErrors: HotelFormErrors = {}

            // FAQ以外のエラーを再検証
            Object.keys(prev).forEach((key) => {
                if (
                    !key.startsWith(
                        'hotel.hotel_faqs.',
                    ) &&
                    nextErrors[key]?.length > 0
                ) {
                    remainingErrors[key] = nextErrors[key]
                }
            })

            // FAQのエラーを新しいインデックスに移動
            faqs.forEach((faq, newIndex) => {
                const oldIndex =
                    formData.hotel_faqs.findIndex(
                        (item) =>
                            item.client_id === faq.client_id,
                    )

                if (oldIndex === -1) {
                    return
                }

                const oldPrefix =
                    `hotel.hotel_faqs.${oldIndex}.`

                const newPrefix =
                    `hotel.hotel_faqs.${newIndex}.`

                Object.keys(prev).forEach((key) => {
                    if (!key.startsWith(oldPrefix)) {
                        return
                    }

                    const field = key.slice(
                        oldPrefix.length,
                    )

                    const newKey =
                        `${newPrefix}${field}`

                    if (nextErrors[newKey]?.length > 0) {
                        remainingErrors[newKey] =
                            nextErrors[newKey]
                    }
                })
            })

            return remainingErrors
        })

        // APIエラーの解除・インデックス更新
        setServerErrors((prev) => {
            if (Object.keys(prev).length === 0) {
                return prev
            }

            let remainingErrors = remapHotelArrayErrors(
                prev,
                'hotel.hotel_faqs',
                formData.hotel_faqs,
                nextFormData.hotel_faqs,
                (faq) => faq.client_id,
            )

            // FAQの追加・削除を確認
            const hasFaqSelectionChanged =
                formData.hotel_faqs.length !== faqs.length ||
                formData.hotel_faqs.some(
                    (previousFaq) =>
                        !faqs.some(
                            (faq) =>
                                faq.client_id ===
                                previousFaq.client_id,
                        ),
                )

            // FAQ配列全体のAPIエラーを解除
            if (hasFaqSelectionChanged) {
                remainingErrors = clearHotelFormErrors(
                    remainingErrors,
                    ['hotel.hotel_faqs'],
                )
            }

            return remainingErrors
        })
    }

    // 犬種別受け入れ条件の更新
    function updateDogAcceptances(
        acceptances: HotelDogAcceptanceFormData[],
    ) {
        const nextFormData: HotelEditFormData = {
            ...formData,
            hotel_dog_acceptances: acceptances,
        }

        setFormData(nextFormData)

        // フロントエンドのエラーを再検証
        setValidationErrors((prev) => {
            if (Object.keys(prev).length === 0) {
                return prev
            }

            const nextErrors = validateHotelForm(
                nextFormData,
                masterData,
            )

            const remainingErrors: HotelFormErrors = {}

            // 犬種別設定以外のエラーを再検証
            Object.keys(prev).forEach((key) => {
                if (
                    !key.startsWith(
                        'hotel.hotel_dog_acceptances.',
                    ) &&
                    nextErrors[key]?.length > 0
                ) {
                    remainingErrors[key] = nextErrors[key]
                }
            })

            // 犬種別エラーを新しいインデックスに移動
            acceptances.forEach(
                (acceptance, newIndex) => {
                    const oldIndex =
                        formData.hotel_dog_acceptances.findIndex(
                            (item) =>
                                item.dog_breed_id ===
                                acceptance.dog_breed_id,
                        )

                    if (oldIndex === -1) {
                        return
                    }

                    const oldPrefix =
                        `hotel.hotel_dog_acceptances.${oldIndex}.`

                    const newPrefix =
                        `hotel.hotel_dog_acceptances.${newIndex}.`

                    Object.keys(prev).forEach((key) => {
                        if (!key.startsWith(oldPrefix)) {
                            return
                        }

                        const field = key.slice(
                            oldPrefix.length,
                        )

                        const newKey =
                            `${newPrefix}${field}`

                        if (nextErrors[newKey]?.length > 0) {
                            remainingErrors[newKey] =
                                nextErrors[newKey]
                        }
                    })
                },
            )

            return remainingErrors
        })

        // APIエラーの解除・インデックス更新
        setServerErrors((prev) => {
            if (Object.keys(prev).length === 0) {
                return prev
            }

            let remainingErrors = remapHotelArrayErrors(
                prev,
                'hotel.hotel_dog_acceptances',
                formData.hotel_dog_acceptances,
                nextFormData.hotel_dog_acceptances,
                (acceptance) => acceptance.dog_breed_id,
            )

            // 犬種別設定の追加・削除を確認
            const hasBreedSelectionChanged =
                formData.hotel_dog_acceptances.length !==
                    acceptances.length ||
                formData.hotel_dog_acceptances.some(
                    (previousAcceptance) =>
                        !acceptances.some(
                            (acceptance) =>
                                acceptance.dog_breed_id ===
                                previousAcceptance.dog_breed_id,
                        ),
                )

            const fieldsToClear: string[] = []

            let hasAcceptedChanged = false

            // 受け入れ可否が変更された犬種を確認
            acceptances.forEach(
                (acceptance, newIndex) => {
                    const previousAcceptance =
                        formData.hotel_dog_acceptances.find(
                            (item) =>
                                item.dog_breed_id ===
                                acceptance.dog_breed_id,
                        )

                    if (
                        !previousAcceptance ||
                        previousAcceptance.accepted ===
                            acceptance.accepted
                    ) {
                        return
                    }

                    hasAcceptedChanged = true

                    const prefix =
                        `hotel.hotel_dog_acceptances.${newIndex}`

                    // 受け入れ可否に依存するエラーを解除
                    fieldsToClear.push(
                        `${prefix}.accepted`,
                        `${prefix}.max_dogs`,
                        `${prefix}.weight_limit`,
                        `${prefix}.notes`,
                    )
                },
            )

            // 犬種別設定の構成が変化した場合
            if (hasBreedSelectionChanged) {
                fieldsToClear.push(
                    'hotel.hotel_dog_acceptances',
                )
            }

            // 公開条件に影響する変更があった場合
            if (
                hasBreedSelectionChanged ||
                hasAcceptedChanged
            ) {
                fieldsToClear.push('hotel.published')
            }

            remainingErrors = clearHotelFormErrors(
                remainingErrors,
                fieldsToClear,
            )

            return remainingErrors
        })
    }

    // 宿画像の更新

    function updateImages(
        images: HotelImageItem[],
    ) {
        const selectedIds = new Set(
            formData.hotel_experiences.map(
                (experience) => experience.experience_id,
            ),
        )

        const newImages: HotelImageFormData[] = []
        const existingImages: ExistingHotelImageFormData[] = []

        // 統合された画像をAPI送信用の形式に振り分ける
        images.forEach((image, index) => {
            const commonAttributes = {
                experience_id: selectedIds.has(image.experience_id)
                    ? image.experience_id
                    : '',
                caption: image.caption,
                sort_order: index + 1,
                is_primary: image.is_primary,
            }

            if (image.kind === 'new') {
                newImages.push({
                    client_id: image.client_id,
                    image: image.image,
                    ...commonAttributes,
                })
            } else {
                existingImages.push({
                    id: image.id,
                    image_url: image.image_url,
                    ...commonAttributes,
                })
            }
        })

        // 削除された登録済み画像のIDを取得
        const remainingExistingIds = new Set(
            existingImages.map((image) => image.id),
        )

        const removedExistingIds =
            formData.existing_hotel_images
                .filter(
                    (image) => !remainingExistingIds.has(image.id),
                )
                .map((image) => image.id)

        // 削除予定の画像IDを保持
        const deletedImageIds = [
            ...new Set([
                ...formData.deleted_hotel_image_ids,
                ...removedExistingIds,
            ]),
        ]

        const nextFormData: HotelEditFormData = {
            ...formData,
            hotel_images: newImages,
            existing_hotel_images: existingImages,
            deleted_hotel_image_ids: deletedImageIds,
        }

        setFormData(nextFormData)

        // フロントエンドのエラーを再検証
        setValidationErrors((prev) => {
            if (Object.keys(prev).length === 0) {
                return prev
            }

            const nextErrors = validateHotelForm(
                nextFormData,
                masterData,
            )

            const remainingErrors: HotelFormErrors = {}

            // 画像の個別項目以外のエラーを再検証
            Object.keys(prev).forEach((key) => {
                if (
                    !key.startsWith('hotel.hotel_images.') &&
                    !key.startsWith('hotel.existing_hotel_images.') &&
                    nextErrors[key]?.length > 0
                ) {
                    remainingErrors[key] = nextErrors[key]
                }
            })

            // 画像のエラーを新しいインデックスに移動
            function remapImageValidationErrors<T>(
                arrayField: string,
                previousImages: T[],
                nextImages: T[],
                getImageId: (image: T) => string,
            ) {
                nextImages.forEach((image, newIndex) => {
                    const oldIndex = previousImages.findIndex(
                        (item) =>
                            getImageId(item) === getImageId(image),
                    )

                    if (oldIndex === -1) {
                        return
                    }

                    const oldPrefix =
                        `${arrayField}.${oldIndex}.`

                    const newPrefix =
                        `${arrayField}.${newIndex}.`

                    Object.keys(prev).forEach((key) => {
                        if (!key.startsWith(oldPrefix)) {
                            return
                        }

                        const field = key.slice(
                            oldPrefix.length,
                        )

                        const newKey = `${newPrefix}${field}`

                        if (nextErrors[newKey]?.length > 0) {
                            remainingErrors[newKey] =
                                nextErrors[newKey]
                        }
                    })
                })
            }

            // 新規画像のエラーを更新
            remapImageValidationErrors(
                'hotel.hotel_images',
                formData.hotel_images,
                nextFormData.hotel_images,
                (image) => image.client_id,
            )

            // 登録済み画像のエラーを更新
            remapImageValidationErrors(
                'hotel.existing_hotel_images',
                formData.existing_hotel_images,
                nextFormData.existing_hotel_images,
                (image) => String(image.id),
            )

            return remainingErrors
        })

        // APIエラーの解除・インデックス更新
        setServerErrors((prev) => {
            if (Object.keys(prev).length === 0) {
                return prev
            }

            // 新規画像のAPIエラーを更新
            let remainingErrors = remapHotelArrayErrors(
                prev,
                'hotel.hotel_images',
                formData.hotel_images,
                nextFormData.hotel_images,
                (image) => image.client_id,
            )

            // 登録済み画像のAPIエラーを更新
            remainingErrors = remapHotelArrayErrors(
                remainingErrors,
                'hotel.existing_hotel_images',
                formData.existing_hotel_images,
                nextFormData.existing_hotel_images,
                (image) => String(image.id),
            )

            // 変更前の全画像の識別子とメイン画像設定
            const previousImages = new Map<string, boolean>([
                ...formData.hotel_images.map(
                    (image): [string, boolean] => [
                        `new-${image.client_id}`,
                        image.is_primary,
                    ],
                ),
                ...formData.existing_hotel_images.map(
                    (image): [string, boolean] => [
                        `existing-${image.id}`,
                        image.is_primary,
                    ],
                ),
            ])

            // 変更後の全画像の識別子とメイン画像設定
            const nextImages = new Map<string, boolean>([
                ...nextFormData.hotel_images.map(
                    (image): [string, boolean] => [
                        `new-${image.client_id}`,
                        image.is_primary,
                    ],
                ),
                ...nextFormData.existing_hotel_images.map(
                    (image): [string, boolean] => [
                        `existing-${image.id}`,
                        image.is_primary,
                    ],
                ),
            ])

            // 全画像の追加・削除を確認
            const hasImageSelectionChanged =
                previousImages.size !== nextImages.size ||
                Array.from(previousImages.keys()).some(
                    (id) => !nextImages.has(id),
                )

            // 全画像のメイン画像の変更を確認
            const hasPrimaryChanged =
                Array.from(nextImages.entries()).some(
                    ([id, isPrimary]) =>
                        previousImages.has(id) &&
                        previousImages.get(id) !== isPrimary,
                )

            const fieldsToClear: string[] = []

            // 画像の追加・削除は公開条件にも影響する
            if (hasImageSelectionChanged) {
                fieldsToClear.push(
                    'hotel.hotel_images',
                    'hotel.hotel_images.base',
                    'hotel.existing_hotel_images',
                    'hotel.existing_hotel_images.base',
                    'hotel.published',
                )
            }

            // 削除予定IDが変更された場合
            if (removedExistingIds.length > 0) {
                fieldsToClear.push(
                    'hotel.deleted_hotel_image_ids',
                )
            }

            // メイン画像に関するエラーを解除
            if (
                hasPrimaryChanged ||
                hasImageSelectionChanged
            ) {
                fieldsToClear.push(
                    'hotel.hotel_images',
                    'hotel.hotel_images.base',
                    'hotel.existing_hotel_images',
                    'hotel.existing_hotel_images.base',
                )

                nextFormData.hotel_images.forEach(
                    (_, index) => {
                        fieldsToClear.push(
                            `hotel.hotel_images.${index}.is_primary`,
                        )
                    },
                )

                nextFormData.existing_hotel_images.forEach(
                    (_, index) => {
                        fieldsToClear.push(
                            `hotel.existing_hotel_images.${index}.is_primary`,
                        )
                    },
                )
            }

            remainingErrors = clearHotelFormErrors(
                remainingErrors,
                fieldsToClear,
            )

            return remainingErrors
        })
    }

    function handleErrorClick(targetId: string) {
        const target = document.getElementById(targetId)

        if (!target) {
            return
        }

        target.focus({
            preventScroll: true,
        })

        target.scrollIntoView({
            behavior: 'smooth',
            block: 'center',
        })
    }

    // キャンセル処理
    function handleCancel() {
        if (submittingRef.current) return

        // 登録・更新完了後は確認なしで戻る
        if (savedHotel !== null) {
            navigate(returnPath)
            return
        }

        const cancelLabel = mode === 'edit' ? '編集' : '登録'

        const confirmed = window.confirm(
            `${cancelLabel}をキャンセルしますか？\n` +
            '入力した内容は保存されません。',
        )

        if (confirmed) {
            navigate(returnPath)
        }
    }

    // 宿登録処理
    async function handleSubmit(
        event: FormEvent<HTMLFormElement>,
    ) {
        event.preventDefault()

        // 二重送信・画像確認中・登録完了後の送信を防止
        if (
            submittingRef.current ||
            isImageValidating ||
            savedHotel !== null
        ) {
            return
        }

        // フロントエンドバリデーション
        const errors = validateHotelForm(
            formData,
            masterData,
        )

        setValidationErrors(errors)

        // 入力エラーがある場合はAPIへ送信しない
        if (Object.keys(errors).length > 0) {
            setErrorScrollCount((prev) => prev + 1)
            return
        }

        // 実際に送信処理を開始する段階で
        // 前回のAPIエラーを初期化
        setErrorMessage('')
        setServerErrors({})

        submittingRef.current = true
        setIsSubmitting(true)

        try {
            const response = mode === 'edit'
                 ? await updateHotel(hotelId, formData)
                 : await createHotel(formData)

            setSavedHotel(response)
        } catch (error) {
            if (error instanceof HotelApiError) {
                setErrorMessage(error.message)

                setServerErrors(
                    convertHotelApiErrors(error.errors),
                )
            } else if (error instanceof Error) {
                setErrorMessage(error.message)
            } else {
                setErrorMessage(
                        `宿の${actionLabel}に失敗しました`,
                )
            }

            // APIエラー・通信エラー発生時も
            // エラー一覧へ自動スクロール
            setErrorScrollCount((prev) => prev + 1)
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

    if (savedHotel !== null) {
            return (
                <section
                    className="rounded-xl border border-green-200
                            bg-white p-8 shadow-sm">

                    <h2
                        role="status"
                        className="mb-4 text-center text-2xl
                                font-bold text-green-800">
                        {savedHotel.message}
                    </h2>

                    <p className="mb-6 text-center text-gray-600">
                        宿泊施設の{actionLabel}が完了しました。
                    </p>

                    <dl className="space-y-4 rounded-lg
                                bg-green-50 p-6">

                        <div>
                            <dt className="text-sm text-gray-600">
                                宿ID
                            </dt>
                            <dd className="font-medium text-gray-800">
                                {savedHotel.hotel.id}
                            </dd>
                        </div>

                        <div>
                            <dt className="text-sm text-gray-600">
                                宿名
                            </dt>
                            <dd className="font-medium text-gray-800">
                                {savedHotel.hotel.name}
                            </dd>
                        </div>

                        <div>
                            <dt className="text-sm text-gray-600">
                                公開状態
                            </dt>
                            <dd className="font-medium text-gray-800">
                                {savedHotel.hotel.published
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
                            {returnLabel}
                        </button>
                    </div>

                </section>
            )
        }

    return (
        <form
            className="space-y-6"
            onSubmit={handleSubmit}
            noValidate>

            {/* 統合エラー一覧 */}
            {hasFormErrors && (
                <section
                    ref={validationErrorRef}
                    role="alert"
                    className="scroll-mt-24 rounded-xl border border-red-200 bg-red-50 p-6"
                >
                    <h2 className="text-lg font-semibold text-red-800">
                        {hasDisplayErrors
                            ? '入力内容を確認してください'
                            :  `宿の${actionLabel}に失敗しました` }
                    </h2>

                    {/* API全体・通信などのエラー */}
                    {errorMessage !== '' && (
                        <p className="mt-2 text-sm text-red-700">
                            {errorMessage}
                        </p>
                    )}

                    {/* フロントエンド・APIの項目別エラー */}
                    {hasDisplayErrors && (
                        <>
                            <p className="mt-2 text-sm text-red-700">
                                以下の項目を確認してから{actionLabel}してください。
                            </p>
                            <ul className="list-disc space-y-1 pl-5 text-sm text-red-700">
                                {Object.entries(displayErrors).map(
                                    ([field, messages]) => {
                                        const targetId =
                                            getHotelErrorTargetId(field, formData)

                                        const canNavigate =
                                            targetId !== null &&
                                            (field !== 'hotel.published' ||
                                                formData.published)

                                        return messages.map((message, index) => (
                                            <li key={`${field}-${index}`}>
                                                {canNavigate && targetId !== null ? (
                                                    <button
                                                        type="button"
                                                        onClick={() =>
                                                            handleErrorClick(targetId)
                                                        }
                                                        className="cursor-pointer
                                                                text-left underline
                                                                underline-offset-2
                                                                hover:text-red-900
                                                                focus-visible:outline-2
                                                                focus-visible:outline-offset-2
                                                                focus-visible:outline-red-600"
                                                    >
                                                        {message}
                                                    </button>
                                                ) : (
                                                    <span>{message}</span>
                                                )}
                                            </li>
                                        ))
                                    },
                                )}
                            </ul>
                        </>
                    )}
                </section>
            )}

            <fieldset
                disabled={isSubmitting || isImageValidating}
                className="min-w-0 space-y-6">

                <BasicInfoSection
                    formData={formData}
                    prefectures={masterData.prefectures}
                    onChange={updateField}
                    errors={displayErrors}
                />

                <ExperienceSection
                    experiences={masterData.experiences}
                    selectedExperiences={formData.hotel_experiences}
                    onChange={updateExperiences}
                    errors={displayErrors}
                />

                <DogAcceptanceSection
                    formData={formData}
                    dogBreeds={masterData.dog_breeds}
                    onSizeChange={updateField}
                    onBreedChange={updateDogAcceptances}
                    errors={displayErrors}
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

                <SpotSection
                    selectedSpotIds={formData.spot_ids}
                    onChange={(spotIds) =>
                        updateField('spot_ids', spotIds)
                    }
                    errors={displayErrors}
                />


                <FaqSection
                    faqs={formData.hotel_faqs}
                    onChange={updateFaqs}
                    errors={displayErrors}
                />

                <HotelImageSection
                    images={formData.hotel_images}
                    existingImages={formData.existing_hotel_images}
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
                    errors={displayErrors}
                />

            </fieldset>

            <HotelFormActions
                mode={mode}
                published={formData.published}
                isImageValidating={isImageValidating}
                isSubmitting={isSubmitting}
                onCancel={handleCancel}
            />

        </form>
    )
}

export default HotelForm