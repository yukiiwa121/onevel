import { useId, useState } from 'react'
import type { Prefecture } from '../../types/master'

type PrefectureSelectorProps = {
    prefectures: Prefecture[]
    selectedIds: number[]
    onChange: (ids: number[]) => void
    isLoading: boolean
    errorMessage: string
    onRetry: () => void
    layout?: 'horizontal' | 'vertical'
}

const MAX_PREFECTURES = 47

const inputClassName =
    'h-10 w-full rounded-lg border border-gray-300 ' +
    'bg-white px-3 py-2 text-sm text-gray-800 ' +
    'focus:border-green-600 focus:outline-none ' +
    'focus:ring-1 focus:ring-green-600 ' +
    'disabled:cursor-not-allowed disabled:bg-gray-100'

function PrefectureSelector({
    prefectures,
    selectedIds,
    onChange,
    isLoading,
    errorMessage,
    onRetry,
    layout = 'vertical',
}: PrefectureSelectorProps) {
    const selectId = useId()

    const [selectedPrefectureId, setSelectedPrefectureId] =
        useState('')

    const isLimitReached =
        selectedIds.length >= MAX_PREFECTURES

    const isDisabled =
        isLoading || Boolean(errorMessage) || isLimitReached

    // 未選択の都道府県
    const availablePrefectures = prefectures.filter(
        (prefecture) => !selectedIds.includes(prefecture.id),
    )

    const canAddPrefecture =
        !isDisabled &&
        availablePrefectures.some(
            (prefecture) =>
                String(prefecture.id) === selectedPrefectureId,
        )

    // 都道府県を追加
    function addPrefecture() {
        if (!canAddPrefecture) return

        onChange([
            ...selectedIds,
            Number(selectedPrefectureId),
        ])

        setSelectedPrefectureId('')
    }

    // 選択した都道府県を解除
    function removePrefecture(prefectureId: number) {
        onChange(
            selectedIds.filter((id) => id !== prefectureId),
        )
    }

    // 選択した都道府県をすべて解除
    function clearPrefectures() {
        onChange([])
        setSelectedPrefectureId('')
    }

    return (
        <div className="space-y-3">
            <div>
                <h3 className="font-semibold text-green-800">
                    都道府県
                </h3>

                <p className="mt-1 text-xs text-gray-600">
                    複数の都道府県を選択できます
                </p>
            </div>

            {/* 読み込み中 */}
            {isLoading && (
                <p role="status" className="text-sm text-gray-500">
                    都道府県一覧を読み込み中です...
                </p>
            )}

            {/* エラー表示 */}
            {errorMessage && (
                <div role="alert" className="space-y-2">
                    <p className="text-sm text-red-600">
                        {errorMessage}
                    </p>

                    <button
                        type="button"
                        onClick={onRetry}
                        className="text-sm font-medium
                                   text-green-700 hover:underline"
                    >
                        再取得する
                    </button>
                </div>
            )}

            {/* 都道府県選択 */}
            <div className={
                layout === 'horizontal'
                    ? 'grid grid-cols-1 gap-3 md:grid-cols-[minmax(0,1fr)_auto] md:items-end'
                    : 'space-y-3'
            }>
                <div className="min-w-0">
                    <label
                        htmlFor={selectId}
                        className="mb-1 block text-sm
                                   font-medium text-gray-700"
                    >
                        都道府県を選択
                    </label>

                    <select
                        id={selectId}
                        value={
                            availablePrefectures.some(
                                (prefecture) =>
                                    String(prefecture.id) ===
                                    selectedPrefectureId,
                            )
                                ? selectedPrefectureId
                                : ''
                        }
                        onChange={(event) =>
                            setSelectedPrefectureId(
                                event.target.value,
                            )
                        }
                        disabled={isDisabled}
                        className={inputClassName}
                    >
                        <option value="">
                            都道府県を選択してください
                        </option>

                        {availablePrefectures.map((prefecture) => (
                            <option
                                key={prefecture.id}
                                value={prefecture.id}
                            >
                                {prefecture.name}
                            </option>
                        ))}
                    </select>
                </div>

                {/* 追加ボタン */}
                <button
                    type="button"
                    onClick={addPrefecture}
                    disabled={!canAddPrefecture}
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

            {!isDisabled && availablePrefectures.length === 0 && (
                <p className="text-xs text-gray-500">
                    選択できる都道府県がありません
                </p>
            )}

            {/* 選択済み都道府県 */}
            <div>
                <div className="mb-2 flex items-center justify-between">
                    <span className="text-sm font-medium text-gray-700">
                        選択した都道府県
                    </span>

                    <span className="text-xs text-gray-500">
                        {selectedIds.length} / {MAX_PREFECTURES}
                    </span>
                </div>

                {selectedIds.length === 0 ? (
                    <p className="text-sm text-gray-500">
                        都道府県は選択されていません
                    </p>
                ) : (
                    <ul className={
                        layout === 'horizontal'
                            ? 'flex flex-wrap gap-2'
                            : 'space-y-2'
                    }>
                        {selectedIds.map((id) => {
                            const prefecture = prefectures.find(
                                (item) => item.id === id,
                            )

                            const prefectureName =
                                prefecture?.name ??
                                `都道府県ID: ${id}`

                            return (
                                <li
                                    key={id}
                                    className="flex items-center
                                               justify-between gap-2
                                               rounded-lg bg-green-50
                                               px-3 py-2"
                                >
                                    <span className="text-sm text-green-800">
                                        {prefectureName}
                                    </span>

                                    <button
                                        type="button"
                                        onClick={() =>
                                            removePrefecture(id)
                                        }
                                        aria-label={`${prefectureName}を解除`}
                                        className="shrink-0 text-sm
                                                   text-gray-500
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
                    選択できる都道府県の上限に達しました
                </p>
            )}

            {selectedIds.length > 0 && (
                <button
                    type="button"
                    onClick={clearPrefectures}
                    className="text-sm text-green-700 hover:underline"
                >
                    すべて解除
                </button>
            )}
        </div>
    )
}

export default PrefectureSelector