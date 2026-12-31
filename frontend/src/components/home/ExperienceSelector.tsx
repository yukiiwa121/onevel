import { experiences } from '../../data/experiences'
import ExperiencesCard from './ExperienceCard'
import { useEffect, useId, useState } from'react'
import { useNavigate } from 'react-router'
import { getExperiences } from '../../api/masters'
import DogBreedSelector from '../common/DogBreedSelector'
import { useDogBreeds } from '../../hooks/useDogBreeds'
import PrefectureSelector from '../hotels/PrefectureSelector'
import { usePrefectures } from '../../hooks/usePrefectures'

 function ExperienceSelector() {
     const [selectedIds, setSelectedIds] = useState<string[]>([])
      // 体験カテゴリー別の宿件数
     const [hotelCounts, setHotelCounts] = useState<Record<string, number>>({})
     const [selectedDogBreedIds, setSelectedDogBreedIds] =
        useState<number[]>([])
     const {
        dogBreeds,
        isLoading: isDogBreedsLoading,
        errorMessage: dogBreedsErrorMessage,
        retry: retryDogBreeds,
     } = useDogBreeds()
     // 都道府県の選択状態
     const [selectedPrefectureIds, setSelectedPrefectureIds] =
        useState<number[]>([])

     // 検索条件の開閉状態
     const [isFilterOpen, setIsFilterOpen] = useState(false)
     const filterPanelId = useId()

     // 都道府県マスタの取得
     const {
        prefectures,
        isLoading: isPrefecturesLoading,
        errorMessage: prefecturesErrorMessage,
        retry: retryPrefectures,
     } = usePrefectures()
     // 体験カテゴリー別の宿件数を取得
     useEffect(() => {
         const controller = new AbortController()

         async function fetchHotelCounts() {
             try {
                 const response = await getExperiences(controller.signal)

                 if (controller.signal.aborted) return

                 const counts: Record<string, number> = {}

                 response.forEach((experience) => {
                      counts[experience.slug] = experience.hotel_count
                    })

                 setHotelCounts(counts)
                } catch {
                    if (controller.signal.aborted) return

                    setHotelCounts({})
                }
            }

            void fetchHotelCounts()

            return () => {
                controller.abort()
            }
        }, [])

     const toggleExperience = (id: string) => {
         setSelectedIds((prev) =>
             prev.includes(id) ? 
             prev.filter((selectedId) => selectedId !== id) : [...prev, id]
            )
        }
     const navigate = useNavigate()

     const handleSearch = () => {
        if (
            selectedIds.length === 0 &&
            selectedDogBreedIds.length === 0 &&
            selectedPrefectureIds.length === 0
        ) return

        const params = new URLSearchParams()

        if (selectedIds.length > 0) {
            params.set(
                'experiences',
                selectedIds.join(','),
            )
        }
        // 犬種別検索条件
        if (selectedDogBreedIds.length > 0) {
            params.set(
                'dog_breed_ids',
                selectedDogBreedIds.join(','),
            )
        }
        // 都道府県検索条件
        if (selectedPrefectureIds.length > 0) {
            params.set(
                'prefecture_ids',
                selectedPrefectureIds.join(','),
            )
        }

        navigate(`/hotels?${params.toString()}`)
     }

     // 選択中の検索条件
        const selectedConditions = [
            ...selectedIds.map((id) => ({
                key: `experience-${id}`,
                name: experiences.find(
                    (experience) => experience.id === id,
                )?.name ?? id,
            })),

            ...selectedDogBreedIds.map((id) => ({
                key: `dog-breed-${id}`,
                name: dogBreeds.find(
                    (breed) => breed.id === id,
                )?.name ?? `犬種ID: ${id}`,
            })),

            ...selectedPrefectureIds.map((id) => ({
                key: `prefecture-${id}`,
                name: prefectures.find(
                    (prefecture) => prefecture.id === id,
                )?.name ?? `都道府県ID: ${id}`,
            })),
        ]

     return (
         <section className="bg-onevel-cream px-6 pb-16 pt-10 md:pb-24 md:pt-14">
             <div className="mx-auto max-w-6xl">
                <h2 className="mb-4 text-center font-onevel-serif
                               text-2xl font-semibold leading-relaxed
                               tracking-wide text-onevel-primary md:text-3xl">
                     愛犬が喜ぶ体験から、旅を探そう
                </h2>

                <div
                    aria-hidden="true"
                    className="mx-auto mb-5 h-px w-16
                               bg-onevel-primary/40"/>

                <p className="mb-10 text-center text-sm
                             leading-relaxed text-onevel-text/80
                             md:mb-12 md:text-base">
                      愛犬と楽しみたい体験を選んで、特別なひとときを過ごせる宿を見つけよう
                </p>

                 <div className="flex flex-wrap justify-center gap-6">
                     {experiences.map((experience) => (
                          <div 
                             key={experience.id}
                             className="w-full sm:w-[calc((100%-3rem)/3)]"
                            >
                             <ExperiencesCard
                                 name={experience.name}
                                 description={experience.description}
                                 image={experience.image}
                                 hotelCount={hotelCounts[experience.id]}
                                 selected={selectedIds.includes(experience.id)}
                                 onClick={() => toggleExperience(experience.id)}
                               />
                            </div>
                       ))}
                 </div>

                {/* こだわり検索条件 */}
                <div className="mx-auto mt-10 w-full max-w-6xl
                                overflow-hidden rounded-xl border
                                border-onevel-primary/15 bg-white">

                    {/* 折りたたみボタン */}
                    <button
                        type="button"
                        onClick={() => setIsFilterOpen((prev) => !prev)}
                        aria-expanded={isFilterOpen}
                        aria-controls={filterPanelId}
                        className="flex w-full items-center justify-between
                                gap-4 px-5 py-5 text-left
                                transition-colors hover:bg-onevel-soft-green/30
                                focus-visible:outline-2
                                focus-visible:-outline-offset-2
                                focus-visible:outline-onevel-primary
                                sm:px-6"
                    >
                        <span className="flex min-w-0 items-center gap-3">
                            {/* 検索条件アイコン */}
                            <svg
                                aria-hidden="true"
                                viewBox="0 0 24 24"
                                fill="none"
                                stroke="currentColor"
                                strokeWidth="1.5"
                                strokeLinecap="round"
                                className="h-6 w-6 shrink-0 text-onevel-primary"
                            >
                                <path d="M4 7h16M4 12h16M4 17h16" />
                                <circle cx="8" cy="7" r="2" fill="white" />
                                <circle cx="16" cy="12" r="2" fill="white" />
                                <circle cx="10" cy="17" r="2" fill="white" />
                            </svg>

                            <span className="block">
                                <span className="font-semibold text-onevel-primary">
                                    こだわり条件で絞り込む
                                </span>

                                <span className="ml-2 text-xs text-gray-500">
                                    （任意）
                                </span>

                                <span className="mt-1 block text-xs text-gray-600
                                            sm:text-sm">
                                    犬種・都道府県を指定できます
                                </span>
                            </span>
                        </span>

                        {/* 開閉アイコン */}
                        <svg
                            aria-hidden="true"
                            viewBox="0 0 24 24"
                            fill="none"
                            stroke="currentColor"
                            strokeWidth="1.5"
                            strokeLinecap="round"
                            strokeLinejoin="round"
                            className={`h-5 w-5 shrink-0
                                        text-onevel-primary
                                        transition-transform duration-500 ease-in-out
                                        ${isFilterOpen ? 'rotate-180' : ''}`}
                        >
                            <path d="m6 9 6 6 6-6" />
                        </svg>
                    </button>

                    {/* 検索条件フォーム */}
                    <div
                        id={filterPanelId}
                        inert={!isFilterOpen}
                        className={`grid transition-[grid-template-rows,opacity]
                                        duration-500 ease-in-out
                                        motion-reduce:transition-none
                                        ${isFilterOpen
                                            ? 'grid-rows-[1fr] opacity-100'
                                            : 'grid-rows-[0fr] opacity-0'
                                        }`}
                        >
                            <div className="min-h-0 overflow-hidden">
                                <div className="border-t border-onevel-primary/10
                                                px-5 py-6 sm:px-6">
                         {/* 犬種選択 */}
                        <DogBreedSelector
                            dogBreeds={dogBreeds}
                            selectedIds={selectedDogBreedIds}
                            onChange={setSelectedDogBreedIds}
                            isLoading={isDogBreedsLoading}
                            errorMessage={dogBreedsErrorMessage}
                            onRetry={retryDogBreeds}
                            layout="horizontal"
                        />

                        {/* 区切り線 */}
                        <div className="my-6 border-t border-gray-200" />

                        {/* 都道府県選択 */}
                        <PrefectureSelector
                            prefectures={prefectures}
                            selectedIds={selectedPrefectureIds}
                            onChange={setSelectedPrefectureIds}
                            isLoading={isPrefecturesLoading}
                            errorMessage={prefecturesErrorMessage}
                            onRetry={retryPrefectures}
                            layout="horizontal"
                        />
                     </div>
                   </div>
                 </div>
                </div>
                {/* 選択中の検索条件・検索ボタン */}
                <div className="mt-8 flex flex-col gap-6
                                lg:flex-row lg:items-center
                                lg:justify-between">

                    {/* 選択中の検索条件 */}
                    <div className="min-w-0 flex-1">
                        <h3 className="mb-3 text-sm font-semibold
                                    text-onevel-primary">
                            選択中の検索条件
                        </h3>

                        {selectedConditions.length === 0 ? (
                            <p className="text-sm text-gray-500">
                                検索条件は選択されていません
                            </p>
                        ) : (
                            <ul className="flex flex-wrap gap-2">
                                {selectedConditions.map((condition) => (
                                    <li
                                        key={condition.key}
                                        className="max-w-full break-words
                                                rounded-full bg-onevel-soft-green
                                                px-4 py-2 text-sm
                                                text-onevel-primary"
                                    >
                                        {condition.name}
                                    </li>
                                ))}
                            </ul>
                        )}
                    </div>

                    {/* 検索ボタン */}
                    <button
                        type="button"
                        onClick={handleSearch}
                        disabled={
                            selectedIds.length === 0 &&
                            selectedDogBreedIds.length === 0 &&
                            selectedPrefectureIds.length === 0
                        }
                        className="flex w-full shrink-0 items-center
                                justify-center gap-3 rounded-full
                                bg-onevel-accent px-10 py-4
                                font-semibold text-white
                                transition-colors
                                hover:bg-onevel-primary
                                focus-visible:outline-2
                                focus-visible:outline-offset-4
                                focus-visible:outline-onevel-primary
                                disabled:cursor-not-allowed
                                disabled:opacity-50
                                disabled:hover:bg-onevel-accent
                                lg:w-auto"
                    >
                        <svg
                            aria-hidden="true"
                            viewBox="0 0 24 24"
                            fill="none"
                            stroke="currentColor"
                            strokeWidth="1.8"
                            strokeLinecap="round"
                            className="h-5 w-5 shrink-0"
                        >
                            <circle cx="11" cy="11" r="7" />
                            <path d="m16 16 4 4" />
                        </svg>

                        この条件で宿を探す
                    </button>
                </div>
             </div>
          </section>
        )
    }

export default ExperienceSelector
