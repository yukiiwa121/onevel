import { useEffect, useRef, useState } from 'react'
import type { ChangeEvent, FormEvent } from 'react'
import type {
    DogProfile,
    DogProfileFormData,
    DogProfileFormErrors,
    DogGender,
} from '../../types/dogProfile'
import { DogProfileApiError } from '../../api/dogProfiles'
import { useDogBreeds } from '../../hooks/useDogBreeds'
import {
    validateDogProfile,
    MAX_DOG_NAME_LENGTH,
    MAX_DOG_MEMO_LENGTH,
    MAX_DOG_WEIGHT,
} from '../../utils/dogProfileValidation'
import DogProfilePhoto from './DogProfilePhoto'
import { validateHotelImage, IMAGE_ACCEPT, } from '../../utils/hotelImageValidation'

type DogProfileFormProps = {
    dogProfile: DogProfile | null
    onSubmit: (data: DogProfileFormData) => Promise<void>
    onCancel: () => void
}

// フォームの初期値
function buildInitialForm(
    dogProfile: DogProfile | null,
): DogProfileFormData {
    return {
        name: dogProfile?.name ?? '',
        dog_breed_id:
            dogProfile?.dog_breed_id.toString() ?? '',
        gender: dogProfile?.gender ?? '',
        birthday: dogProfile?.birthday ?? '',
        weight: dogProfile?.weight?.toString() ?? '',
        travel_memo: dogProfile?.travel_memo ?? '',
        travel_notes: dogProfile?.travel_notes ?? '',
        photo: null,
        remove_photo: false,
    }
}

// 入力欄の共通スタイル
const INPUT_CLASS =
    'w-full rounded-lg border border-gray-300 ' +
    'bg-white px-4 py-3 text-sm text-gray-800 ' +
    'focus:border-green-600 focus:outline-none ' +
    'focus:ring-1 focus:ring-green-600 ' +
    'disabled:cursor-not-allowed disabled:opacity-50'

// 項目別エラー表示
function FieldError({
    message,
}: {
    message?: string
}) {
    if (!message) {
        return null
    }

    return (
        <p className="mt-1 text-sm text-red-600" role="alert">
            {message}
        </p>
    )
}

function DogProfileForm({
    dogProfile,
    onSubmit,
    onCancel,
}: DogProfileFormProps) {
    const isEdit = dogProfile !== null

    const [form, setForm] =
        useState<DogProfileFormData>(
            () => buildInitialForm(dogProfile),
        )

    const [fieldErrors, setFieldErrors] =
        useState<DogProfileFormErrors>({})

    const [errorMessage, setErrorMessage] =
        useState('')

    const [isSubmitting, setIsSubmitting] =
        useState(false)

    const [breedKeyword, setBreedKeyword] =
        useState('')

    const submittingRef = useRef(false)

    // 写真選択関連
    const [previewUrl, setPreviewUrl] =
        useState<string | null>(null)

    const [isValidatingPhoto, setIsValidatingPhoto] =
        useState(false)

    const mountedRef = useRef(false)

    const photoInputRef =
        useRef<HTMLInputElement>(null)

    const validatingPhotoRef = useRef(false)

    const {
        dogBreeds,
        isLoading: isBreedsLoading,
        errorMessage: breedErrorMessage,
        retry: retryDogBreeds,
    } = useDogBreeds()

    // フォームのマウント状態を管理
    useEffect(() => {
        mountedRef.current = true

        return () => {
            mountedRef.current = false
        }
    }, [])

    // プレビューURLの解放
    useEffect(() => {
        return () => {
            if (previewUrl) {
                URL.revokeObjectURL(previewUrl)
            }
        }
    }, [previewUrl])

    // 犬種名による絞り込み
    const filteredDogBreeds = dogBreeds.filter(
        (breed) =>
            breed.id.toString() === form.dog_breed_id ||
            breed.name.includes(breedKeyword.trim()),
    )

    // 登録済み写真
    const existingPhotoUrl =
        dogProfile?.photo_url ?? null

    // 現在表示する写真
    const displayedPhotoUrl =
        previewUrl ??
        (form.remove_photo ? null : existingPhotoUrl)

    // 登録済み写真の有無
    const hasExistingPhoto =
        existingPhotoUrl !== null

    // 新しく選択した写真の有無
    const hasSelectedPhoto =
        form.photo !== null

    // ブラウザのローカル日付
    const today = new Date()

    const maxBirthday = [
        today.getFullYear(),
        String(today.getMonth() + 1).padStart(2, '0'),
        String(today.getDate()).padStart(2, '0'),
    ].join('-')

    // フォームの入力値変更
    function handleChange<K extends keyof DogProfileFormData>(
        field: K,
        value: DogProfileFormData[K],
    ) {
        setForm((previous) => ({
            ...previous,
            [field]: value,
        }))

        setFieldErrors((previous) => ({
            ...previous,
            [field]: undefined,
        }))

        setErrorMessage('')
    }

    // 写真選択
    async function handlePhotoChange(
        event: ChangeEvent<HTMLInputElement>,
    ) {
        const file = event.target.files?.[0]

        // 同じファイルを再選択できるようにする
        event.target.value = ''

        if (
            !file ||
            submittingRef.current ||
            validatingPhotoRef.current
        ) {
            return
        }

        validatingPhotoRef.current = true
        setIsValidatingPhoto(true)

        try {
            // 既存の宿画像バリデーションを再利用
            const validationError =
                await validateHotelImage(file)

            // フォーム破棄後は処理を中止
            if (!mountedRef.current) {
                return
            }

            if (validationError) {
                setFieldErrors((previous) => ({
                    ...previous,
                    photo: validationError,
                }))

                return
            }

            const objectUrl =
                URL.createObjectURL(file)

            setPreviewUrl(objectUrl)

            setForm((previous) => ({
                ...previous,
                photo: file,
                remove_photo: false,
            }))

            setFieldErrors((previous) => ({
                ...previous,
                photo: undefined,
                remove_photo: undefined,
            }))

            setErrorMessage('')
        } catch {
            if (mountedRef.current) {
                setFieldErrors((previous) => ({
                    ...previous,
                    photo: '写真の読み込みに失敗しました',
                }))
            }
        } finally {
            validatingPhotoRef.current = false

            if (mountedRef.current) {
            setIsValidatingPhoto(false)
            }
        }
    }

    // 写真選択の取り消し
    function handleCancelPhotoSelection() {
        if (
            submittingRef.current ||
            validatingPhotoRef.current
        ) {
            return
        }

        setPreviewUrl(null)

        setForm((previous) => ({
            ...previous,
            photo: null,
            remove_photo: false,
        }))

        setFieldErrors((previous) => ({
            ...previous,
            photo: undefined,
            remove_photo: undefined,
        }))

        setErrorMessage('')
    }

    // 登録済み写真の削除予約
    function handleRemovePhoto() {
        if (
            !hasExistingPhoto ||
            submittingRef.current ||
            validatingPhotoRef.current
        ) {
            return
        }

        setPreviewUrl(null)

        setForm((previous) => ({
            ...previous,
            photo: null,
            remove_photo: true,
        }))

        setFieldErrors((previous) => ({
            ...previous,
            photo: undefined,
            remove_photo: undefined,
        }))

        setErrorMessage('')
    }

    // フォーム送信
    async function handleSubmit(
        event: FormEvent<HTMLFormElement>,
    ) {
        event.preventDefault()

        if (
            submittingRef.current ||
            validatingPhotoRef.current ||
            isBreedsLoading ||
            breedErrorMessage
        ) {
            return
        }

        const errors = validateDogProfile(
            form,
            dogBreeds,
        )

        setFieldErrors(errors)
        setErrorMessage('')

        if (Object.keys(errors).length > 0) {
            setErrorMessage(
                '入力内容を確認してください',
            )
            return
        }

        submittingRef.current = true
        setIsSubmitting(true)

        try {
            await onSubmit(form)
        } catch (error) {
            if (error instanceof DogProfileApiError) {
                const apiErrors: DogProfileFormErrors = {}

                for (const item of error.errors) {
                    switch (item.field) {
                        case 'name':
                        case 'dog_breed_id':
                        case 'gender':
                        case 'birthday':
                        case 'weight':
                        case 'travel_memo':
                        case 'travel_notes':
                        case 'photo':
                        case 'remove_photo':
                            apiErrors[item.field] =
                                item.message
                            break

                        case 'dog_breed':
                            apiErrors.dog_breed_id =
                                item.message
                            break
                    }
                }

                setFieldErrors(apiErrors)
                setErrorMessage(
                    error.errors.find(
                        (item) => item.field === 'base',
                    )?.message ?? error.message,
                )
            } else {
                setErrorMessage(
                    '愛犬プロフィールの保存に失敗しました',
                )
            }
        } finally {
            submittingRef.current = false
            setIsSubmitting(false)
        }
    }

    return (
        <section
            className="rounded-2xl border border-gray-200
                       bg-white p-5 shadow-sm sm:p-8"
        >
            <h2 className="text-xl font-bold text-green-800">
                {isEdit
                    ? '愛犬プロフィール編集'
                    : '愛犬プロフィール登録'}
            </h2>

            <p className="mt-2 text-sm text-gray-600">
                愛犬の基本情報や旅行メモを登録できます。
            </p>

            <form
                onSubmit={handleSubmit}
                noValidate
                className="mt-6 space-y-6"
            >
                {/* 愛犬写真 */}
                <div className="flex flex-col items-center gap-3">
                    <DogProfilePhoto
                        name={form.name || '愛犬'}
                        photoUrl={displayedPhotoUrl}
                        className="h-32 w-32 rounded-full"
                    />

                    {/* ファイル選択欄 */}
                    <input
                        ref={photoInputRef}
                        type="file"
                        accept={IMAGE_ACCEPT}
                        onChange={handlePhotoChange}
                        disabled={
                            isSubmitting ||
                            isValidatingPhoto
                        }
                        className="hidden"
                    />

                    {/* 写真選択・変更ボタン */}
                    <button
                        type="button"
                        onClick={() =>
                            photoInputRef.current?.click()
                        }
                        disabled={
                            isSubmitting ||
                            isValidatingPhoto
                        }
                        className="rounded-lg border
                                border-green-600 px-4 py-2
                                text-sm font-medium
                                text-green-700 hover:bg-green-50
                                disabled:cursor-not-allowed
                                disabled:opacity-50"
                    >
                        {isValidatingPhoto
                            ? '写真を確認中...'
                            : displayedPhotoUrl
                                ? '写真を変更'
                                : '写真を選択'}
                    </button>

                    {/* 選択した写真の取り消し */}
                    {hasSelectedPhoto && (
                        <button
                            type="button"
                            onClick={handleCancelPhotoSelection}
                            disabled={
                                isSubmitting ||
                                isValidatingPhoto
                            }
                            className="text-sm text-gray-600
                                    underline hover:text-gray-800
                                    disabled:opacity-50"
                        >
                            写真選択を取り消す
                        </button>
                    )}

                    {/* 登録済み写真の削除 */}
                    {hasExistingPhoto &&
                        !form.remove_photo &&
                        !hasSelectedPhoto && (
                            <button
                                type="button"
                                onClick={handleRemovePhoto}
                                disabled={
                                    isSubmitting ||
                                    isValidatingPhoto
                                }
                                className="text-sm text-red-600
                                        underline hover:text-red-700
                                        disabled:opacity-50"
                            >
                                写真を削除
                            </button>
                        )}

                    {/* 写真削除の取り消し */}
                    {form.remove_photo && (
                        <div className="text-center">
                            <p className="text-xs text-red-600">
                                保存すると登録済み写真が削除されます
                            </p>

                            <button
                                type="button"
                                onClick={handleCancelPhotoSelection}
                                disabled={
                                    isSubmitting ||
                                    isValidatingPhoto
                                }
                                className="mt-2 text-sm
                                        text-gray-600 underline
                                        disabled:opacity-50"
                            >
                                写真削除を取り消す
                            </button>
                        </div>
                    )}

                    <p className="text-xs text-gray-500">
                        JPEG・PNG・WebP / 5MB以下
                    </p>

                    <FieldError message={fieldErrors.photo} />

                    <FieldError message={fieldErrors.remove_photo} />
                </div>
                {/* 名前 */}
                <div>
                    <label
                        htmlFor="dog-name"
                        className="mb-2 block text-sm
                                   font-semibold text-gray-800"
                    >
                        愛犬の名前
                        <span className="ml-2 text-xs text-red-600">
                            必須
                        </span>
                    </label>

                    <input
                        id="dog-name"
                        type="text"
                        value={form.name}
                        onChange={(event) =>
                            handleChange('name', event.target.value)
                        }
                        placeholder="例：レオ"
                        required
                        disabled={isSubmitting}
                        aria-invalid={Boolean(fieldErrors.name)}
                        className={INPUT_CLASS}
                    />

                    <p className="mt-1 text-right text-xs text-gray-500">
                        {Array.from(form.name).length}
                        {' / '}
                        {MAX_DOG_NAME_LENGTH}文字
                    </p>

                    <FieldError message={fieldErrors.name} />
                </div>

                {/* 犬種 */}
                <div>
                    <label
                        htmlFor="dog-breed"
                        className="mb-2 block text-sm
                                   font-semibold text-gray-800"
                    >
                        犬種
                        <span className="ml-2 text-xs text-red-600">
                            必須
                        </span>
                    </label>

                    <input
                        type="search"
                        aria-label="犬種名で検索"
                        value={breedKeyword}
                        onChange={(event) =>
                            setBreedKeyword(event.target.value)
                        }
                        placeholder="犬種名で検索"
                        disabled={
                            isSubmitting ||
                            isBreedsLoading ||
                            Boolean(breedErrorMessage)
                        }
                        className={`${INPUT_CLASS} mb-2`}
                    />

                    <select
                        id="dog-breed"
                        value={form.dog_breed_id}
                        onChange={(event) =>
                            handleChange(
                                'dog_breed_id',
                                event.target.value,
                            )
                        }
                        required
                        disabled={
                            isSubmitting ||
                            isBreedsLoading ||
                            Boolean(breedErrorMessage)
                        }
                        aria-invalid={Boolean(
                            fieldErrors.dog_breed_id,
                        )}
                        className={INPUT_CLASS}
                    >
                        <option value="">
                            {isBreedsLoading
                                ? '犬種を読み込み中...'
                                : '犬種を選択してください'}
                        </option>

                        {filteredDogBreeds.map((breed) => (
                            <option
                                key={breed.id}
                                value={breed.id}
                            >
                                {breed.name}
                            </option>
                        ))}
                    </select>

                    {breedErrorMessage && (
                        <div className="mt-2">
                            <p className="text-sm text-red-600">
                                {breedErrorMessage}
                            </p>

                            <button
                                type="button"
                                onClick={retryDogBreeds}
                                disabled={isSubmitting}
                                className="mt-2 text-sm
                                           font-medium
                                           text-green-700 underline"
                            >
                                犬種を再読み込み
                            </button>
                        </div>
                    )}

                    {!isBreedsLoading &&
                        !breedErrorMessage &&
                        filteredDogBreeds.length === 0 && (
                            <p className="mt-2 text-sm text-gray-500">
                                該当する犬種がありません
                            </p>
                        )}

                    <FieldError
                        message={fieldErrors.dog_breed_id}
                    />
                </div>

                {/* 性別 */}
                <fieldset disabled={isSubmitting}>
                    <legend
                        className="mb-2 text-sm
                                   font-semibold text-gray-800"
                    >
                        性別
                    </legend>

                    <div className="grid grid-cols-3 gap-2">
                        {([
                            {
                                value: 'male',
                                label: '♂ オス',
                                color: 'text-blue-600',
                            },
                            {
                                value: 'female',
                                label: '♀ メス',
                                color: 'text-pink-500',
                            },
                            {
                                value: '',
                                label: '未設定',
                                color: 'text-gray-600',
                            },
                        ] as const).map((option) => (
                            <label
                                key={option.value}
                                className={`flex cursor-pointer
                                            items-center
                                            justify-center gap-2
                                            rounded-lg border-2
                                            px-2 py-3 text-sm
                                            ${option.color}
                                            ${
                                                form.gender === option.value
                                                    ? 'border-green-600 bg-green-50'
                                                    : 'border-gray-200'
                                            }`}
                            >
                                <input
                                    type="radio"
                                    name="dog-gender"
                                    value={option.value}
                                    checked={
                                        form.gender === option.value
                                    }
                                    onChange={(event) =>
                                        handleChange(
                                            'gender',
                                            event.target.value as DogGender | '',
                                        )
                                    }
                                    className="accent-green-600"
                                />

                                {option.label}
                            </label>
                        ))}
                    </div>

                    <FieldError message={fieldErrors.gender} />
                </fieldset>

                {/* 生年月日・体重 */}
                <div className="grid gap-4 sm:grid-cols-2">
                    <div>
                        <label
                            htmlFor="dog-birthday"
                            className="mb-2 block text-sm
                                       font-semibold text-gray-800"
                        >
                            生年月日
                            <span className="ml-2 text-xs text-red-600">
                                必須
                            </span>
                        </label>

                        <input
                            id="dog-birthday"
                            type="date"
                            value={form.birthday}
                            max={maxBirthday}
                            onChange={(event) =>
                                handleChange(
                                    'birthday',
                                    event.target.value,
                                )
                            }
                            required
                            disabled={isSubmitting}
                            aria-invalid={Boolean(
                                fieldErrors.birthday,
                            )}
                            className={INPUT_CLASS}
                        />

                        <FieldError
                            message={fieldErrors.birthday}
                        />
                    </div>

                    <div>
                        <label
                            htmlFor="dog-weight"
                            className="mb-2 block text-sm
                                       font-semibold text-gray-800"
                        >
                            体重（kg）
                        </label>

                        <input
                            id="dog-weight"
                            type="number"
                            min="0.01"
                            max={MAX_DOG_WEIGHT}
                            step="0.01"
                            value={form.weight}
                            onChange={(event) =>
                                handleChange(
                                    'weight',
                                    event.target.value,
                                )
                            }
                            placeholder="例：10.5"
                            disabled={isSubmitting}
                            aria-invalid={Boolean(
                                fieldErrors.weight,
                            )}
                            className={INPUT_CLASS}
                        />

                        <FieldError
                            message={fieldErrors.weight}
                        />
                    </div>
                </div>

                {/* 旅行メモ・注意事項 */}
                {([
                    {
                        field: 'travel_memo',
                        label: '旅行メモ',
                        placeholder:
                            '旅行時の持ち物やお気に入りのおもちゃなど',
                    },
                    {
                        field: 'travel_notes',
                        label: '旅行時の注意事項',
                        placeholder:
                            '移動時や宿泊時に気をつけることなど',
                    },
                ] as const).map((item) => (
                    <div key={item.field}>
                        <label
                            htmlFor={item.field}
                            className="mb-2 block text-sm
                                       font-semibold text-gray-800"
                        >
                            {item.label}
                        </label>

                        <textarea
                            id={item.field}
                            value={form[item.field]}
                            onChange={(event) =>
                                handleChange(
                                    item.field,
                                    event.target.value,
                                )
                            }
                            placeholder={item.placeholder}
                            rows={4}
                            disabled={isSubmitting}
                            aria-invalid={Boolean(
                                fieldErrors[item.field],
                            )}
                            className={`${INPUT_CLASS} resize-y`}
                        />

                        <p className="mt-1 text-right text-xs text-gray-500">
                            {Array.from(form[item.field]).length}
                            {' / '}
                            {MAX_DOG_MEMO_LENGTH}文字
                        </p>

                        <FieldError
                            message={fieldErrors[item.field]}
                        />
                    </div>
                ))}

                {/* 保存エラー */}
                {errorMessage && (
                    <div
                        role="alert"
                        className="rounded-lg border border-red-200
                                   bg-red-50 p-4 text-sm text-red-600"
                    >
                        {errorMessage}
                    </div>
                )}

                {/* 操作ボタン */}
                <div className="flex flex-wrap gap-3">
                    <button
                        type="button"
                        onClick={onCancel}
                        disabled={isSubmitting || isValidatingPhoto}
                        className="flex-1 rounded-xl border
                                   border-gray-300 px-4 py-3
                                   text-sm font-semibold
                                   text-gray-700 hover:bg-gray-50
                                   disabled:opacity-50"
                    >
                        キャンセル
                    </button>

                    <button
                        type="submit"
                        disabled={
                            isSubmitting ||
                            isValidatingPhoto ||
                            isBreedsLoading ||
                            Boolean(breedErrorMessage)
                        }
                        className="flex-1 rounded-xl bg-green-700
                                   px-4 py-3 text-sm font-semibold
                                   text-white hover:bg-green-800
                                   disabled:cursor-not-allowed
                                   disabled:opacity-50"
                    >
                        {isSubmitting
                            ? '保存中...'
                            : isEdit
                                ? '変更を保存する'
                                : '愛犬を登録する'}
                    </button>
                </div>
            </form>
        </section>
    )
}

export default DogProfileForm