import { useId, useState } from 'react'
import type { DogBreed } from '../../types/master'

type DogBreedSelectorProps = {
    dogBreeds: DogBreed[]
    selectedIds: number[]
    onChange: (ids: number[]) => void
    isLoading: boolean
    errorMessage: string
    onRetry: () => void
    layout?: 'horizontal' | 'vertical'
}

const MAX_DOG_BREEDS = 3

const inputClassName =
    'h-10 w-full rounded-lg border border-gray-300 ' +
    'bg-white px-3 py-2 text-sm text-gray-800 ' +
    'focus:border-green-600 focus:outline-none ' +
    'focus:ring-1 focus:ring-green-600 ' +
    'disabled:cursor-not-allowed disabled:bg-gray-100'

function DogBreedSelector({
    dogBreeds,
    selectedIds,
    onChange,
    isLoading,
    errorMessage,
    onRetry,
    layout = 'vertical',
}: DogBreedSelectorProps) {
    const inputId = useId()
    const selectId = useId()

    const [searchKeyword, setSearchKeyword] = useState('')
    const [selectedBreedId, setSelectedBreedId] = useState('')

    const isLimitReached =
        selectedIds.length >= MAX_DOG_BREEDS

    const isDisabled =
        isLoading || Boolean(errorMessage) || isLimitReached

    // 未選択かつ検索条件に一致する犬種
    const availableBreeds = dogBreeds.filter((breed) => {
        const isSelected = selectedIds.includes(breed.id)

        const matchesKeyword = breed.name.includes(
            searchKeyword.trim(),
        )

        return !isSelected && matchesKeyword
    })

    const canAddBreed =
        !isDisabled &&
        availableBreeds.some(
            (breed) => String(breed.id) === selectedBreedId,
        )

    // 犬種を追加
    function addBreed() {
        if (!canAddBreed) return

        onChange([
            ...selectedIds,
            Number(selectedBreedId),
        ])

        setSelectedBreedId('')
        setSearchKeyword('')
    }

    // 選択した犬種を解除
    function removeBreed(breedId: number) {
        onChange(
            selectedIds.filter((id) => id !== breedId),
        )
    }

    // 選択した犬種をすべて解除
    function clearBreeds() {
        onChange([])
        setSelectedBreedId('')
        setSearchKeyword('')
    }

    return (
        <div className="space-y-3">
            <div>
                <h3 className="font-semibold text-green-800">
                    犬種
                </h3>

                <p className="mt-1 text-xs text-gray-600">
                    最大3犬種まで選択できます
                </p>
            </div>

            {isLoading && (
                <p role="status" className="text-sm text-gray-500">
                    犬種一覧を読み込み中です...
                </p>
            )}

            {errorMessage && (
                <div role="alert" className="space-y-2">
                    <p className="text-sm text-red-600">
                        {errorMessage}
                    </p>

                    <button
                        type="button"
                        onClick={onRetry}
                        className="text-sm font-medium text-green-700 hover:underline"
                    >
                        再取得する
                    </button>
                </div>
            )}

            {/* 犬種検索・選択 */}
            <div className={
                layout === 'horizontal'
                    ? 'grid grid-cols-1 gap-3 md:grid-cols-[minmax(0,1fr)_minmax(0,1fr)_auto] md:items-end'
                    : 'space-y-3'}>

                {/* 犬種名検索 */}
                <div className="min-w-0">
                    <label
                        htmlFor={inputId}
                        className="mb-1 block text-sm font-medium text-gray-700"
                    >
                        犬種名で検索
                    </label>

                    <input
                        id={inputId}
                        type="text"
                        value={searchKeyword}
                        onChange={(event) => {
                            setSearchKeyword(event.target.value)
                            setSelectedBreedId('')
                        }}
                        placeholder="例：柴犬、ゴールデン"
                        disabled={isDisabled}
                        className={inputClassName}
                    />
                </div>

                {/* 犬種選択 */}
                <div className="min-w-0">
                    <label
                        htmlFor={selectId}
                        className="mb-1 block text-sm font-medium text-gray-700"
                    >
                        犬種を選択
                    </label>

                    <select
                        id={selectId}
                        value={selectedBreedId}
                        onChange={(event) =>
                            setSelectedBreedId(event.target.value)
                        }
                        disabled={isDisabled}
                        className={inputClassName}
                    >
                        <option value="">
                            犬種を選択してください
                        </option>

                        {availableBreeds.map((breed) => (
                            <option
                                key={breed.id}
                                value={breed.id}
                            >
                                {breed.name}
                            </option>
                        ))}
                    </select>
                </div>

                {/* 追加ボタン */}
                <button
                    type="button"
                    onClick={addBreed}
                    disabled={!canAddBreed}
                    className={`h-10 rounded-lg bg-green-700
                                px-3 py-2 text-sm font-medium
                                text-white hover:bg-green-800
                                disabled:cursor-not-allowed
                                disabled:opacity-50 ${
                                    layout === 'vertical'
                                        ? 'w-full'
                                        : 'w-full md:w-auto'
                                }`}
                >
                    追加
                </button>
            </div>

            {!isDisabled && availableBreeds.length === 0 && (
                <p className="text-xs text-gray-500">
                    該当する犬種がありません
                </p>
            )}

            {/* 選択済み犬種 */}
            <div>
                <div className="mb-2 flex items-center justify-between">
                    <span className="text-sm font-medium text-gray-700">
                        選択した犬種
                    </span>

                    <span className="text-xs text-gray-500">
                        {selectedIds.length} / {MAX_DOG_BREEDS}
                    </span>
                </div>

                {selectedIds.length === 0 ? (
                    <p className="text-sm text-gray-500">
                        犬種は選択されていません
                    </p>
                ) : (
                    <ul className={ layout === 'horizontal'
                                     ? 'flex flex-wrap gap-2'
                                     : 'space-y-2'}>
                        {selectedIds.map((id) => {
                            const breed = dogBreeds.find(
                                (item) => item.id === id,
                            )

                            const breedName =
                                breed?.name ?? `犬種ID: ${id}`

                            return (
                                <li
                                    key={id}
                                    className="flex items-center justify-between
                                               gap-2 rounded-lg bg-green-50
                                               px-3 py-2"
                                >
                                    <span className="text-sm text-green-800">
                                        {breedName}
                                    </span>

                                    <button
                                        type="button"
                                        onClick={() => removeBreed(id)}
                                        aria-label={`${breedName}を解除`}
                                        className="shrink-0 text-sm text-gray-500
                                                   hover:text-red-600"
                                    >
                                        ×
                                    </button>
                                </li>
                            )
                        })}
                    </ul>
                )}
            </div>

            {isLimitReached && (
                <p className="text-xs text-gray-600">
                    選択できる犬種の上限に達しました
                </p>
            )}

            {selectedIds.length > 0 && (
                <button
                    type="button"
                    onClick={clearBreeds}
                    className="text-sm text-green-700 hover:underline"
                >
                    すべて解除
                </button>
            )}
        </div>
    )
}

export default DogBreedSelector