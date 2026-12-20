import { useState } from 'react'
import type {
    HotelFormData,
    HotelDogAcceptanceFormData,
    HotelFormErrors,
} from '../../../types/hotel'
import type {
    DogBreed,
    DogSize,
} from '../../../types/master'
import FieldError from './FieldError'

type SizeField =
    | 'accepts_small_dogs'
    | 'accepts_medium_dogs'
    | 'accepts_large_dogs'
    | 'accepts_giant_dogs'

type DogAcceptanceSectionProps = {
    formData: HotelFormData
    dogBreeds: DogBreed[]
    onSizeChange: (
        field: SizeField,
        value: boolean,
    ) => void
    onBreedChange: (
        acceptances: HotelDogAcceptanceFormData[],
    ) => void
    errors: HotelFormErrors
}

const SIZE_OPTIONS: {
    field: SizeField
    label: string
}[] = [
    {
        field: 'accepts_small_dogs',
        label: '小型犬',
    },
    {
        field: 'accepts_medium_dogs',
        label: '中型犬',
    },
    {
        field: 'accepts_large_dogs',
        label: '大型犬',
    },
    {
        field: 'accepts_giant_dogs',
        label: '超大型犬',
    },
]

const SIZE_LABELS: Record<DogSize, string> = {
    small: '小型犬',
    medium: '中型犬',
    large: '大型犬',
    giant: '超大型犬',
}

const SIZE_ORDER: DogSize[] = [
    'small',
    'medium',
    'large',
    'giant',
]

const inputClassName =
    'w-full rounded-lg border border-gray-300 ' +
    'bg-white px-4 py-3 text-gray-800 ' +
    'focus:border-green-600 focus:outline-none ' +
    'focus:ring-1 focus:ring-green-600 ' +
    'disabled:cursor-not-allowed disabled:bg-gray-100'

const labelClassName =
    'mb-2 block text-sm font-medium text-gray-700'

function DogAcceptanceSection({
    formData,
    dogBreeds,
    onSizeChange,
    onBreedChange,
    errors,
}: DogAcceptanceSectionProps) {
    const [searchKeyword, setSearchKeyword] = useState('')
    const [selectedBreedId, setSelectedBreedId] = useState('')

    const acceptances = formData.hotel_dog_acceptances

    // 未登録かつ検索条件に一致する犬種
    const availableBreeds = dogBreeds.filter((breed) => {
        const isRegistered = acceptances.some(
            (acceptance) =>
                acceptance.dog_breed_id === String(breed.id),
        )

        const matchesKeyword = breed.name.includes(
            searchKeyword.trim(),
        )

        return !isRegistered && matchesKeyword
    })

    // 犬種別設定を追加
    function addBreed() {
        if (!selectedBreedId) return

        const isAvailable = availableBreeds.some(
            (breed) => String(breed.id) === selectedBreedId,
        )

        if (!isAvailable) return

        onBreedChange([
            ...acceptances,
            {
                dog_breed_id: selectedBreedId,
                accepted: true,
                max_dogs: '',
                weight_limit: '',
                notes: '',
            },
        ])

        setSelectedBreedId('')
        setSearchKeyword('')
    }

    // 犬種別設定を削除
    function removeBreed(breedId: string) {
        onBreedChange(
            acceptances.filter(
                (acceptance) =>
                    acceptance.dog_breed_id !== breedId,
            ),
        )
    }

    // 受け入れ可否を更新
    function updateAccepted(
        breedId: string,
        accepted: boolean,
    ) {
        onBreedChange(
            acceptances.map((acceptance) => {
                if (acceptance.dog_breed_id !== breedId) {
                    return acceptance
                }

                if (!accepted) {
                    return {
                        ...acceptance,
                        accepted: false,
                        max_dogs: '',
                        weight_limit: '',
                        notes: '',
                    }
                }

                return {
                    ...acceptance,
                    accepted: true,
                }
            }),
        )
    }

    // 個別の宿泊条件を更新
    function updateCondition(
        breedId: string,
        field: 'max_dogs' | 'weight_limit' | 'notes',
        value: string,
    ) {
        onBreedChange(
            acceptances.map((acceptance) =>
                acceptance.dog_breed_id === breedId &&
                acceptance.accepted
                    ? {
                        ...acceptance,
                        [field]: value,
                    }
                    : acceptance,
            ),
        )
    }

    return (
        <section
            aria-labelledby="dog-acceptance-heading"
            className="rounded-xl bg-white p-6 shadow-sm">

            <h2
                id="dog-acceptance-heading"
                className="mb-6 border-b border-gray-200
                           pb-4 text-xl font-bold text-green-800">
                犬の受け入れ条件
            </h2>

            {/* サイズ別受け入れ設定 */}
            <div className="mb-8">
                <h3 className="mb-2 font-bold text-gray-800">
                    サイズ別受け入れ設定
                </h3>

                <p className="mb-4 text-sm text-gray-600">
                    受け入れ可能な犬のサイズを選択してください。
                </p>

                <div className="grid grid-cols-1 gap-3
                                sm:grid-cols-2">

                    {SIZE_OPTIONS.map(({ field, label }) => (
                        <label
                            key={field}
                            className={`flex cursor-pointer
                                items-center gap-3 rounded-lg
                                border p-4 ${
                                    formData[field]
                                        ? 'border-green-300 bg-green-50'
                                        : 'border-gray-200 bg-white'
                                }`}>

                            <input
                                type="checkbox"
                                checked={formData[field]}
                                onChange={(event) =>
                                    onSizeChange(
                                        field,
                                        event.target.checked,
                                    )
                                }
                                className="h-5 w-5 shrink-0
                                           cursor-pointer
                                           accent-green-600 scheme-light"
                            />

                            <span className="font-medium text-gray-800">
                                {label}
                            </span>
                        </label>
                    ))}

                </div>
            </div>

            {/* 犬種別受け入れ設定 */}
            <div className="border-t border-gray-200 pt-6">

                <h3 className="mb-2 font-bold text-gray-800">
                    犬種別受け入れ設定
                </h3>

                <p className="mb-4 text-sm text-gray-600">
                    サイズ別の条件とは異なる犬種や、
                    個別の宿泊条件がある犬種を設定してください。
                </p>

                <p className="mb-6 rounded-lg bg-green-50
                              p-4 text-sm text-green-800">
                    犬種別の受け入れ設定は、
                    サイズ別の設定より優先されます。
                </p>

                {/* 犬種検索 */}
                <div className="mb-4">
                    <label
                        htmlFor="dog-breed-search"
                        className={labelClassName}>
                        犬種名で検索
                    </label>

                    <input
                        id="dog-breed-search"
                        type="search"
                        value={searchKeyword}
                        onChange={(event) => {
                            setSearchKeyword(event.target.value)
                            setSelectedBreedId('')
                        }}
                        placeholder="ゴールデン、柴犬など"
                        className={inputClassName}
                    />
                </div>

                {/* 犬種選択 */}
                <div className="mb-6">
                    <label
                        htmlFor="dog-breed-select"
                        className={labelClassName}>
                        犬種を選択
                    </label>

                    <div className="flex flex-col gap-3
                                    sm:flex-row">

                        <select
                            id="dog-breed-select"
                            value={selectedBreedId}
                            onChange={(event) =>
                                setSelectedBreedId(event.target.value)
                            }
                            className={inputClassName}>

                            <option value="">
                                犬種を選択してください
                            </option>

                            {SIZE_ORDER.map((size) => {
                                const breeds = availableBreeds.filter(
                                    (breed) => breed.size === size,
                                )

                                if (breeds.length === 0) {
                                    return null
                                }

                                return (
                                    <optgroup
                                        key={size}
                                        label={SIZE_LABELS[size]}>

                                        {breeds.map((breed) => (
                                            <option
                                                key={breed.id}
                                                value={breed.id}>
                                                {breed.name}
                                            </option>
                                        ))}

                                    </optgroup>
                                )
                            })}

                        </select>

                        <button
                            type="button"
                            disabled={!selectedBreedId}
                            onClick={addBreed}
                            className="shrink-0 rounded-lg
                                       bg-green-700 px-6 py-3
                                       font-medium text-white
                                       hover:bg-green-800
                                       disabled:cursor-not-allowed
                                       disabled:bg-gray-300">
                            追加
                        </button>

                    </div>

                    <p className="mt-2 text-xs text-gray-500">
                        選択可能な犬種：{availableBreeds.length}件
                    </p>
                </div>

                {/* 登録済みの犬種別設定 */}
                <div className="space-y-4">

                    <p
                        aria-live="polite"
                        className="text-sm font-medium text-green-700">
                        {acceptances.length}犬種 設定中
                    </p>

                    {acceptances.length === 0 && (
                        <p className="rounded-lg bg-gray-50
                                      p-4 text-sm text-gray-500">
                            犬種別の受け入れ条件は設定されていません。
                        </p>
                    )}

                    {acceptances.map((acceptance, index) => {
                        const breedId = acceptance.dog_breed_id

                        const breed = dogBreeds.find(
                            (item) => String(item.id) === breedId,
                        )

                        const errorPrefix =
                            `hotel.hotel_dog_acceptances.${index}`

                        const breedErrors =
                            errors[`${errorPrefix}.dog_breed_id`]

                        const errorIdPrefix =
                            `dog-acceptance-${acceptance.dog_breed_id}`

                        return (
                            <div
                                key={breedId}
                                id={`dog-acceptance-card-${acceptance.dog_breed_id}`}
                                tabIndex={-1}
                                className="rounded-lg border
                                           border-gray-200 p-4">

                                {/* 犬種名・削除ボタン */}
                                <div className="mb-4 flex flex-wrap
                                                items-center
                                                justify-between gap-2">

                                    <div>
                                        <h4 className="font-bold
                                                       text-gray-800">
                                            {breed?.name ?? '不明な犬種'}
                                        </h4>

                                        {breed && (
                                            <p className="text-xs
                                                          text-gray-500">
                                                {SIZE_LABELS[breed.size]}
                                            </p>
                                        )}
                                    </div>

                                    <button
                                        type="button"
                                        onClick={() =>
                                            removeBreed(breedId)
                                        }
                                        aria-label={`${breed?.name ?? '犬種'}の設定を削除`}
                                        className="rounded-md px-3 py-2
                                                   text-sm text-red-600
                                                   hover:bg-red-50">
                                        削除
                                    </button>
                                    <FieldError
                                        id={`${errorIdPrefix}-breed-error`}
                                        messages={breedErrors}/>
                                </div>

                                {/* 受け入れ可否 */}
                                <fieldset className="mb-4">
                                    <legend className={labelClassName}>
                                        受け入れ可否
                                    </legend>

                                    <div className="flex flex-wrap gap-4">

                                        <label className="flex cursor-pointer
                                                          items-center gap-2">
                                            <input
                                                type="radio"
                                                name={`accepted-${breedId}`}
                                                checked={acceptance.accepted}
                                                onChange={() =>
                                                    updateAccepted(
                                                        breedId,
                                                        true,
                                                    )
                                                }
                                                className="h-5 w-5
                                                           accent-green-600
                                                           scheme-light"
                                            />
                                            受け入れ可
                                        </label>

                                        <label className="flex cursor-pointer
                                                          items-center gap-2">
                                            <input
                                                type="radio"
                                                name={`accepted-${breedId}`}
                                                checked={!acceptance.accepted}
                                                onChange={() =>
                                                    updateAccepted(
                                                        breedId,
                                                        false,
                                                    )
                                                }
                                                className="h-5 w-5
                                                           accent-green-600
                                                           scheme-light"
                                            />
                                            受け入れ不可
                                        </label>

                                    </div>
                                </fieldset>

                                {/* 個別宿泊条件 */}
                                <div className="grid grid-cols-1
                                                gap-4 sm:grid-cols-2">

                                    <div>
                                        <label
                                            htmlFor={`max-dogs-${breedId}`}
                                            className={labelClassName}>
                                            頭数制限（任意）
                                        </label>

                                        <input
                                            id={`max-dogs-${breedId}`}
                                            type="text"
                                            inputMode="numeric"
                                            disabled={!acceptance.accepted}
                                            value={acceptance.max_dogs}
                                            onChange={(event) =>
                                                updateCondition(
                                                    breedId,
                                                    'max_dogs',
                                                    event.target.value,
                                                )
                                            }
                                            placeholder="2"
                                            className={inputClassName}
                                        />
                                    </div>

                                    <div>
                                        <label
                                            htmlFor={`weight-limit-${breedId}`}
                                            className={labelClassName}>
                                            体重制限（任意）
                                        </label>

                                        <input
                                            id={`weight-limit-${breedId}`}
                                            type="text"
                                            disabled={!acceptance.accepted}
                                            value={acceptance.weight_limit}
                                            onChange={(event) =>
                                                updateCondition(
                                                    breedId,
                                                    'weight_limit',
                                                    event.target.value,
                                                )
                                            }
                                            placeholder="30kgまで"
                                            className={inputClassName}
                                        />
                                    </div>

                                </div>

                                {/* 備考 */}
                                <div className="mt-4">
                                    <label
                                        htmlFor={`dog-notes-${breedId}`}
                                        className={labelClassName}>
                                        備考（任意）
                                    </label>

                                    <textarea
                                        id={`dog-notes-${breedId}`}
                                        rows={3}
                                        disabled={!acceptance.accepted}
                                        value={acceptance.notes}
                                        onChange={(event) =>
                                            updateCondition(
                                                breedId,
                                                'notes',
                                                event.target.value,
                                            )
                                        }
                                        placeholder="犬種固有の宿泊条件など"
                                        className={inputClassName}
                                    />
                                </div>

                                {!acceptance.accepted && (
                                    <p className="mt-3 text-xs
                                                  text-red-600">
                                        受け入れ不可のため、
                                        個別の宿泊条件は入力できません。
                                    </p>
                                )}

                            </div>
                        )
                    })}

                </div>
            </div>

        </section>
    )
}

export default DogAcceptanceSection