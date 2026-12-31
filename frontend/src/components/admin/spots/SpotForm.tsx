import { useState, useRef } from 'react'
import type { FormEvent } from 'react'
import { useNavigate } from 'react-router'
import type { SpotMasterData } from '../../../types/master'
import type {
    SpotDetail,
    SpotFormData,
} from '../../../types/spot'
import {
    createSpot,
    updateSpot,
    SpotApiError,
} from '../../../api/spots'
import FieldError from '../hotels/FieldError'
import HotelFormActions from '../hotels/HotelFormActions'

type SpotFormProps = {
    masterData: SpotMasterData
    disabled?: boolean
    onSubmittingChange?: (isSubmitting: boolean) => void
} & (
    | {
        mode: 'create'
        spot?: never
    }
    | {
        mode: 'edit'
        spot: SpotDetail
    }
)

type SpotFormErrors = Record<string, string[]>

const inputClassName =
    'w-full rounded-lg border border-gray-300 ' +
    'bg-white px-4 py-3 text-gray-800 ' +
    'focus:border-green-600 focus:outline-none ' +
    'focus:ring-1 focus:ring-green-600'

const labelClassName =
    'mb-2 block text-sm font-medium text-gray-700'

// 新規登録・編集時の初期値
function createInitialFormData(
    spot?: SpotDetail,
): SpotFormData {
    return {
        name: spot?.name ?? '',
        prefecture_id: spot
            ? String(spot.prefecture_id)
            : '',
        spot_category_id: spot
            ? String(spot.spot_category_id)
            : '',
        experience_id: spot?.experience_id != null
            ? String(spot.experience_id)
            : '',
        address: spot?.address ?? '',
        latitude: spot?.latitude ?? '',
        longitude: spot?.longitude ?? '',
        description: spot?.description ?? '',
        website_url: spot?.website_url ?? '',
        published: spot?.published ?? false,
    }
}
// フォーム入力内容の検証
function validateSpotForm(
    data: SpotFormData,
    masterData: SpotMasterData,
): SpotFormErrors {
    const errors: SpotFormErrors = {}

    if (!data.name.trim()) {
        errors['spot.name'] = [
            'スポット名を入力してください',
        ]
    }

    if (
        !masterData.prefectures.some(
            (item) =>
                String(item.id) === data.prefecture_id,
        )
    ) {
        errors['spot.prefecture_id'] = [
            '都道府県を選択してください',
        ]
    }

    if (
        !masterData.spot_categories.some(
            (item) =>
                String(item.id) === data.spot_category_id,
        )
    ) {
        errors['spot.spot_category_id'] = [
            'スポットカテゴリーを選択してください',
        ]
    }

    if (
        data.experience_id !== '' &&
        !masterData.experiences.some(
            (item) =>
                String(item.id) === data.experience_id,
        )
    ) {
        errors['spot.experience_id'] = [
            '体験カテゴリーが正しくありません',
        ]
    }

    // 緯度の検証
    if (data.latitude !== '') {
        const latitude = Number(data.latitude)

        if (
            !data.latitude.trim() ||
            !Number.isFinite(latitude) ||
            latitude < -90 ||
            latitude > 90
        ) {
            errors['spot.latitude'] = [
                '緯度は-90から90の範囲で入力してください',
            ]
        }
    }

    // 経度の検証
    if (data.longitude !== '') {
        const longitude = Number(data.longitude)

        if (
            !data.longitude.trim() ||
            !Number.isFinite(longitude) ||
            longitude < -180 ||
            longitude > 180
        ) {
            errors['spot.longitude'] = [
                '経度は-180から180の範囲で入力してください',
            ]
        }
    }

    // 公式サイトURLの検証
    if (data.website_url !== '') {
        try {
            const url = new URL(data.website_url)

            if (
                !/^https?:\/\//i.test(data.website_url) ||
                /[\s\\]/.test(data.website_url) ||
                Array.from(data.website_url).some((char) => {
                    const code = char.charCodeAt(0)
                    return code < 32 || code === 127
                }) ||
                !url.hostname ||
                url.username ||
                url.password
            ) {
                throw new Error('Invalid URL')
            }
        } catch {
            errors['spot.website_url'] = [
                '有効なHTTPまたはHTTPSのURLを入力してください',
            ]
        }
    }

    return errors
}
function SpotForm({
    masterData,
    mode,
    spot,
    disabled = false,
    onSubmittingChange,
}: SpotFormProps) {
    const navigate = useNavigate()

    const [formData, setFormData] =
        useState<SpotFormData>(
            () => createInitialFormData(spot),
        )

    const [errors, setErrors] =
        useState<SpotFormErrors>({})

    const [errorMessage, setErrorMessage] =
        useState('')

    const [isSubmitting, setIsSubmitting] =
        useState(false)

    const submittingRef = useRef(false)

    // 入力値の更新
    function handleChange<K extends keyof SpotFormData>(
        field: K,
        value: SpotFormData[K],
    ) {
        setFormData((prev) => ({
            ...prev,
            [field]: value,
        }))

        setErrors((prev) => {
            const next = { ...prev }
            delete next[`spot.${field}`]
            return next
        })
    }

    // キャンセル
    function handleCancel() {
        if (submittingRef.current || disabled) return

        navigate('/admin/spots')
    }

    // 新規登録・更新
    async function handleSubmit(
        event: FormEvent<HTMLFormElement>,
    ) {
        event.preventDefault()

        if (submittingRef.current || disabled) return

        setErrorMessage('')

        const validationErrors = validateSpotForm(
            formData,
            masterData,
        )

        setErrors(validationErrors)

        if (Object.keys(validationErrors).length > 0) {
            setErrorMessage(
                '入力内容を確認してください',
            )
            return
        }

        submittingRef.current = true
        setIsSubmitting(true)
        onSubmittingChange?.(true)
        try {
            if (mode === 'edit' && spot) {
                await updateSpot(spot.id, formData)
            } else {
                await createSpot(formData)
            }

            navigate('/admin/spots', {
                replace: true,
            })
        } catch (error) {
            if (error instanceof SpotApiError) {
                const fieldErrors: SpotFormErrors = {}

                for (const item of error.errors) {
                    fieldErrors[item.field] ??= []
                    fieldErrors[item.field].push(
                        item.message,
                    )
                }

                setErrors(fieldErrors)
                setErrorMessage(error.message)
            } else {
                setErrorMessage(
                    error instanceof Error
                        ? error.message
                        : 'スポットの保存に失敗しました',
                )
            }
        } finally {
        submittingRef.current = false
        setIsSubmitting(false)
        onSubmittingChange?.(false)
    }
    }
        return (
        <form
            onSubmit={handleSubmit}
            noValidate
            className="space-y-6"
        >
            {errorMessage && (
                <div
                    role="alert"
                    className="rounded-xl border border-red-200
                               bg-red-50 p-4 text-sm text-red-700"
                >
                    {errorMessage}
                </div>
            )}

            <fieldset
                disabled={isSubmitting || disabled}
                className="min-w-0 space-y-6
                        disabled:opacity-70"
            >
                <section
                    aria-labelledby="spot-basic-heading"
                    className="rounded-xl bg-white p-6 shadow-sm"
                >
                    <h2
                        id="spot-basic-heading"
                        className="mb-6 border-b border-gray-200
                                   pb-4 text-xl font-bold text-green-800"
                    >
                        基本情報
                    </h2>

                    <div className="space-y-6">

                        {/* スポット名 */}
                        <div>
                            <label
                                htmlFor="spot-name"
                                className={labelClassName}
                            >
                                スポット名
                                <span className="ml-2 text-xs text-red-600">
                                    必須
                                </span>
                            </label>

                            <input
                                id="spot-name"
                                type="text"
                                required
                                value={formData.name}
                                onChange={(event) =>
                                    handleChange('name', event.target.value)
                                }
                                placeholder="例：〇〇ドッグラン"
                                className={inputClassName}
                                aria-invalid={!!errors['spot.name']?.length}
                                aria-describedby={
                                    errors['spot.name']?.length
                                        ? 'spot-name-error'
                                        : undefined
                                }
                            />

                            <FieldError
                                id="spot-name-error"
                                messages={errors['spot.name']}
                            />
                        </div>

                        {/* 都道府県 */}
                        <div>
                            <label
                                htmlFor="spot-prefecture"
                                className={labelClassName}
                            >
                                都道府県
                                <span className="ml-2 text-xs text-red-600">
                                    必須
                                </span>
                            </label>

                            <select
                                id="spot-prefecture"
                                required
                                value={formData.prefecture_id}
                                onChange={(event) =>
                                    handleChange(
                                        'prefecture_id',
                                        event.target.value,
                                    )
                                }
                                className={inputClassName}
                                aria-invalid={
                                    !!errors['spot.prefecture_id']?.length
                                }
                                aria-describedby={
                                    errors['spot.prefecture_id']?.length
                                        ? 'spot-prefecture-error'
                                        : undefined
                                }
                            >
                                <option value="">
                                    都道府県を選択してください
                                </option>

                                {masterData.prefectures.map((prefecture) => (
                                    <option
                                        key={prefecture.id}
                                        value={prefecture.id}
                                    >
                                        {prefecture.name}
                                    </option>
                                ))}
                            </select>

                            <FieldError
                                id="spot-prefecture-error"
                                messages={errors['spot.prefecture_id']}
                            />
                        </div>

                        {/* スポットカテゴリー */}
                        <div>
                            <label
                                htmlFor="spot-category"
                                className={labelClassName}
                            >
                                スポットカテゴリー
                                <span className="ml-2 text-xs text-red-600">
                                    必須
                                </span>
                            </label>

                            <select
                                id="spot-category"
                                required
                                value={formData.spot_category_id}
                                onChange={(event) =>
                                    handleChange(
                                        'spot_category_id',
                                        event.target.value,
                                    )
                                }
                                className={inputClassName}
                                aria-invalid={
                                    !!errors['spot.spot_category_id']?.length
                                }
                                aria-describedby={
                                    errors['spot.spot_category_id']?.length
                                        ? 'spot-category-error'
                                        : undefined
                                }
                            >
                                <option value="">
                                    カテゴリーを選択してください
                                </option>

                                {masterData.spot_categories.map((category) => (
                                    <option
                                        key={category.id}
                                        value={category.id}
                                    >
                                        {category.name}
                                    </option>
                                ))}
                            </select>

                            <FieldError
                                id="spot-category-error"
                                messages={errors['spot.spot_category_id']}
                            />
                        </div>

                        {/* 体験カテゴリー */}
                        <div>
                            <label
                                htmlFor="spot-experience"
                                className={labelClassName}
                            >
                                体験カテゴリー
                                <span className="ml-2 text-xs text-gray-500">
                                    任意
                                </span>
                            </label>

                            <select
                                id="spot-experience"
                                value={formData.experience_id}
                                onChange={(event) =>
                                    handleChange(
                                        'experience_id',
                                        event.target.value,
                                    )
                                }
                                className={inputClassName}
                                aria-invalid={
                                    !!errors['spot.experience_id']?.length
                                }
                                aria-describedby={
                                    errors['spot.experience_id']?.length
                                        ? 'spot-experience-error'
                                        : undefined
                                }
                            >
                                <option value="">指定なし</option>

                                {masterData.experiences.map((experience) => (
                                    <option
                                        key={experience.id}
                                        value={experience.id}
                                    >
                                        {experience.name}
                                    </option>
                                ))}
                            </select>

                            <FieldError
                                id="spot-experience-error"
                                messages={errors['spot.experience_id']}
                            />
                        </div>

                        {/* 住所 */}
                        <div>
                            <label
                                htmlFor="spot-address"
                                className={labelClassName}
                            >
                                住所
                                <span className="ml-2 text-xs text-gray-500">
                                    任意
                                </span>
                            </label>

                            <input
                                id="spot-address"
                                type="text"
                                value={formData.address}
                                onChange={(event) =>
                                    handleChange('address', event.target.value)
                                }
                                placeholder="例：千葉県松戸市〇〇"
                                className={inputClassName}
                                aria-invalid={!!errors['spot.address']?.length}
                                aria-describedby={
                                    errors['spot.address']?.length
                                        ? 'spot-address-error'
                                        : undefined
                                }
                            />

                            <FieldError
                                id="spot-address-error"
                                messages={errors['spot.address']}
                            />
                        </div>

                        {/* 緯度・経度 */}
                        <div className="grid gap-4 sm:grid-cols-2">
                            <div>
                                <label
                                    htmlFor="spot-latitude"
                                    className={labelClassName}
                                >
                                    緯度
                                    <span className="ml-2 text-xs text-gray-500">
                                        任意
                                    </span>
                                </label>

                                <input
                                    id="spot-latitude"
                                    type="number"
                                    min={-90}
                                    max={90}
                                    step="any"
                                    value={formData.latitude}
                                    onChange={(event) =>
                                        handleChange(
                                            'latitude',
                                            event.target.value,
                                        )
                                    }
                                    placeholder="35.0000000"
                                    className={inputClassName}
                                    aria-invalid={
                                        !!errors['spot.latitude']?.length
                                    }
                                    aria-describedby={
                                        errors['spot.latitude']?.length
                                            ? 'spot-latitude-error'
                                            : undefined
                                    }
                                />

                                <FieldError
                                    id="spot-latitude-error"
                                    messages={errors['spot.latitude']}
                                />
                            </div>

                            <div>
                                <label
                                    htmlFor="spot-longitude"
                                    className={labelClassName}
                                >
                                    経度
                                    <span className="ml-2 text-xs text-gray-500">
                                        任意
                                    </span>
                                </label>

                                <input
                                    id="spot-longitude"
                                    type="number"
                                    min={-180}
                                    max={180}
                                    step="any"
                                    value={formData.longitude}
                                    onChange={(event) =>
                                        handleChange(
                                            'longitude',
                                            event.target.value,
                                        )
                                    }
                                    placeholder="139.0000000"
                                    className={inputClassName}
                                    aria-invalid={
                                        !!errors['spot.longitude']?.length
                                    }
                                    aria-describedby={
                                        errors['spot.longitude']?.length
                                            ? 'spot-longitude-error'
                                            : undefined
                                    }
                                />

                                <FieldError
                                    id="spot-longitude-error"
                                    messages={errors['spot.longitude']}
                                />
                            </div>
                        </div>

                        <p className="text-xs text-gray-500">
                            緯度・経度は今後の地図表示機能で使用します。
                            現時点では入力しなくても登録できます。
                        </p>

                        {/* 説明 */}
                        <div>
                            <label
                                htmlFor="spot-description"
                                className={labelClassName}
                            >
                                説明
                                <span className="ml-2 text-xs text-gray-500">
                                    任意
                                </span>
                            </label>

                            <textarea
                                id="spot-description"
                                rows={5}
                                value={formData.description}
                                onChange={(event) =>
                                    handleChange(
                                        'description',
                                        event.target.value,
                                    )
                                }
                                placeholder="スポットの特徴や愛犬同伴時の注意事項など"
                                className={inputClassName}
                                aria-invalid={
                                    !!errors['spot.description']?.length
                                }
                                aria-describedby={
                                    errors['spot.description']?.length
                                        ? 'spot-description-error'
                                        : undefined
                                }
                            />

                            <FieldError
                                id="spot-description-error"
                                messages={errors['spot.description']}
                            />
                        </div>

                        {/* 公式サイトURL */}
                        <div>
                            <label
                                htmlFor="spot-website-url"
                                className={labelClassName}
                            >
                                公式サイトURL
                                <span className="ml-2 text-xs text-gray-500">
                                    任意
                                </span>
                            </label>

                            <input
                                id="spot-website-url"
                                type="url"
                                value={formData.website_url}
                                onChange={(event) =>
                                    handleChange(
                                        'website_url',
                                        event.target.value,
                                    )
                                }
                                placeholder="https://example.com"
                                className={inputClassName}
                                aria-invalid={
                                    !!errors['spot.website_url']?.length
                                }
                                aria-describedby={
                                    errors['spot.website_url']?.length
                                        ? 'spot-website-url-error'
                                        : undefined
                                }
                            />

                            <FieldError
                                id="spot-website-url-error"
                                messages={errors['spot.website_url']}
                            />
                        </div>
                    </div>
                </section>
                {/* 公開設定 */}
                <section
                    aria-labelledby="spot-publish-heading"
                    className="rounded-xl bg-white p-6 shadow-sm"
                >
                    <h2
                        id="spot-publish-heading"
                        className="mb-4 border-b border-gray-200
                                   pb-4 text-xl font-bold text-green-800"
                    >
                        公開設定
                    </h2>

                    <label
                        className={`flex cursor-pointer items-start
                                    gap-3 rounded-lg border p-4 ${
                            formData.published
                                ? 'border-green-300 bg-green-50'
                                : 'border-gray-200 bg-white'
                        }`}
                    >
                        <input
                            id="spot-published"
                            type="checkbox"
                            checked={formData.published}
                            onChange={(event) =>
                                handleChange(
                                    'published',
                                    event.target.checked,
                                )
                            }
                            className="h-5 w-5 cursor-pointer
                                       accent-green-600"
                            aria-invalid={
                                !!errors['spot.published']?.length
                            }
                            aria-describedby={
                                errors['spot.published']?.length
                                    ? 'spot-published-error'
                                    : undefined
                            }
                        />

                        <div>
                            <span className="font-medium text-gray-800">
                                このスポットを公開する
                            </span>

                            <p className="mt-1 text-sm text-gray-600">
                                関連付けられた公開済みの宿の詳細画面に
                                表示されます。
                            </p>
                        </div>
                    </label>

                    <FieldError
                        id="spot-published-error"
                        messages={errors['spot.published']}
                    />

                    <div className="mt-4 flex items-center
                                    justify-between gap-2">
                        <span className="text-sm text-gray-600">
                            保存時の公開状態
                        </span>

                        <span
                            aria-live="polite"
                            className={`text-sm font-medium ${
                                formData.published
                                    ? 'text-green-700'
                                    : 'text-gray-500'
                            }`}
                        >
                            {formData.published ? '公開' : '非公開'}
                        </span>
                    </div>

                    <p className="mt-4 rounded-lg bg-gray-50
                                  p-4 text-sm text-gray-600">
                        公開済みのスポットのみ、新たに宿へ
                        関連付けることができます。
                    </p>
                </section>
            </fieldset>

            <HotelFormActions
                mode={mode}
                published={formData.published}
                isImageValidating={false}
                isSubmitting={isSubmitting || disabled}
                onCancel={handleCancel}
            />
        </form>
    )
}

export default SpotForm