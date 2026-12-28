import { experiences } from '../../data/experiences'
import ExperiencesCard from './ExperienceCard'
import { useEffect, useState } from'react'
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

     return (
         <section className="bg-green-50 px-6 py-16">
             <div className="mx-auto max-w-6xl">
                 <h2 className="mb-4 text-center text-3xl font-bold text-green-800">
                     愛犬と一緒にどんな体験がしたいですか？
                 </h2>

                 <p className="mb-10 text-center text-gray-600">
                      愛犬と楽しみたい体験を選んでぴったりの宿を見つけよう！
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

                 {/* 犬種検索 */}
                 <div className="mx-auto mt-10 w-full max-w-6xl
                                rounded-xl bg-white p-6 shadow-sm">
                    <DogBreedSelector
                        dogBreeds={dogBreeds}
                        selectedIds={selectedDogBreedIds}
                        onChange={setSelectedDogBreedIds}
                        isLoading={isDogBreedsLoading}
                        errorMessage={dogBreedsErrorMessage}
                        onRetry={retryDogBreeds}
                        layout="horizontal"
                    />
                 </div>

                 {/* 都道府県検索 */}
                 <div className="mx-auto mt-6 w-full max-w-6xl
                                rounded-xl bg-white p-6 shadow-sm">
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

                 <div className="mt-10 text-center">
                    <button
                        type="button"
                        onClick={handleSearch}
                        disabled={
                            selectedIds.length === 0 &&
                            selectedDogBreedIds.length === 0 &&
                            selectedPrefectureIds.length === 0
                        }
                        className="rounded-lg bg-green-700
                                px-10 py-4 font-semibold text-white
                                transition-colors hover:bg-green-800
                                disabled:cursor-not-allowed
                                disabled:opacity-50">
                        この条件で宿を探す
                    </button>
                 </div>

             </div>
          </section>
        )
    }

export default ExperienceSelector
