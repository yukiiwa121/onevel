import DogBreedSelector from '../common/DogBreedSelector'
import PrefectureSelector from './PrefectureSelector'
import type { DogBreed, Prefecture} from '../../types/master'

type SearchSidebarProps = {
    dogBreeds: DogBreed[]
    selectedDogBreedIds: number[]
    onDogBreedChange: (ids: number[]) => void
    isDogBreedsLoading: boolean
    dogBreedsErrorMessage: string
    onRetryDogBreeds: () => void

    prefectures: Prefecture[]
    selectedPrefectureIds: number[]
    onPrefectureChange: (ids: number[]) => void
    isPrefecturesLoading: boolean
    prefecturesErrorMessage: string
    onRetryPrefectures: () => void

    onSearch: () => void
}

function SearchSidebar({
    dogBreeds,
    selectedDogBreedIds,
    onDogBreedChange,
    isDogBreedsLoading,
    dogBreedsErrorMessage,
    onRetryDogBreeds,
    prefectures,
    selectedPrefectureIds,
    onPrefectureChange,
    isPrefecturesLoading,
    prefecturesErrorMessage,
    onRetryPrefectures,
    onSearch,
}: SearchSidebarProps) {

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
                <PrefectureSelector
                    prefectures={prefectures}
                    selectedIds={selectedPrefectureIds}
                    onChange={onPrefectureChange}
                    isLoading={isPrefecturesLoading}
                    errorMessage={prefecturesErrorMessage}
                    onRetry={onRetryPrefectures}
                />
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