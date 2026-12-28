import { useState } from 'react'
import DogBreedSelector from '../common/DogBreedSelector'
import type { DogBreed } from '../../types/master'

type SearchSidebarProps = {
    dogBreeds: DogBreed[]
    selectedDogBreedIds: number[]
    onDogBreedChange: (ids: number[]) => void
    isDogBreedsLoading: boolean
    dogBreedsErrorMessage: string
    onRetryDogBreeds: () => void
    onSearch: () => void
}

function SearchSidebar({
    dogBreeds,
    selectedDogBreedIds,
    onDogBreedChange,
    isDogBreedsLoading,
    dogBreedsErrorMessage,
    onRetryDogBreeds,
    onSearch,
}: SearchSidebarProps) {
    const [prefecture, setPrefecture] = useState('')

    return (
        <aside className="rounded-xl bg-white p-5 shadow-sm">
            <h2 className="mb-6 text-lg font-bold text-green-800">
                絞込み検索
            </h2>

            {/* 犬種 */}
            <div className="mb-6">
                <DogBreedSelector
                    dogBreeds={dogBreeds}
                    selectedIds={selectedDogBreedIds}
                    onChange={onDogBreedChange}
                    isLoading={isDogBreedsLoading}
                    errorMessage={dogBreedsErrorMessage}
                    onRetry={onRetryDogBreeds}
                    layout="vertical"
                />
            </div>

            {/* 都道府県 */}
            <div className="mb-6">
                <label
                    htmlFor="prefecture"
                    className="mb-2 block text-sm font-medium text-gray-700"
                >
                    都道府県
                </label>

                <select
                    id="prefecture"
                    value={prefecture}
                    onChange={(event) =>
                        setPrefecture(event.target.value)
                    }
                    className="w-full rounded-lg border border-gray-300
                               bg-white px-3 py-2 text-sm"
                >
                    <option value="">全国</option>
                    <option value="">東京都</option>
                    <option value="">長野県</option>
                    <option value="">静岡県</option>
                </select>
            </div>

            <button
                type="button"
                onClick={onSearch}
                className="w-full rounded-lg bg-green-700
                           px-4 py-3 font-medium text-white
                           hover:bg-green-800"
            >
                この条件で検索
            </button>
        </aside>
    )
}

export default SearchSidebar