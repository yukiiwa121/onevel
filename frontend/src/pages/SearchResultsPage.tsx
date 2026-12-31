import { Link, useSearchParams } from 'react-router' 
import { experiences } from '../data/experiences'
import HotelCard from '../components/hotels/HotelCard'
import { useEffect, useMemo, useState } from 'react'
import SearchSidebar from '../components/hotels/SearchSidebar'
import Header from '../components/common/Header'
import { getPublicHotels } from '../api/hotels'
import type { PublicHotelListItem, HotelPagination, } from '../types/hotel'
import { useDogBreeds } from '../hooks/useDogBreeds'
import { usePrefectures } from '../hooks/usePrefectures'

function SearchResultsPage() {
    const [searchParams, setSearchParams] = useSearchParams()

    // 犬種マスタの取得
    const {
        dogBreeds,
        isLoading: isDogBreedsLoading,
        errorMessage: dogBreedsErrorMessage,
        retry: retryDogBreeds,
    } = useDogBreeds()

    // 都道府県マスタの取得
    const {
        prefectures,
        isLoading: isPrefecturesLoading,
        errorMessage: prefecturesErrorMessage,
        retry: retryPrefectures,
    } = usePrefectures()

    // 宿一覧の取得状態
    const [hotels, setHotels] = useState<PublicHotelListItem[]>([])
    const [pagination, setPagination] = useState<HotelPagination | null>(null)
    const [isLoading, setIsLoading] = useState(true)
    const [errorMessage, setErrorMessage] = useState('')
    const [retryCount, setRetryCount] = useState(0)

    // URLからページ番号を取得
    const pageParam = Number(searchParams.get('page') ?? '1')

    const page =
        Number.isSafeInteger(pageParam) && pageParam > 0
            ? pageParam
            : 1

    //URLからカテゴリーIDを取得
    const experienceIds = useMemo(() => {
         return searchParams.get('experiences') ?.split(',').filter(Boolean) ?? []
      }, [searchParams])

    // URLから犬種IDを取得
    const dogBreedParam = searchParams.get('dog_breed_ids')

    const dogBreedIds = useMemo(() => {
        if (dogBreedParam === null) return []

        return [
            ...new Set(
                dogBreedParam.split(',').map((id) =>
                    Number(id.trim()),
                ),
            ),
        ]
    }, [dogBreedParam])

    // URLの犬種IDを検証
    const isInvalidDogBreedIds =
        dogBreedParam !== null &&
        (
            dogBreedParam.split(',').some(
                (id) => !/^[1-9][0-9]*$/.test(id.trim()),
            ) ||
            dogBreedIds.some(
                (id) => !Number.isSafeInteger(id) || id <= 0,
            ) ||
            dogBreedIds.length > 3
        )

    // URLから都道府県IDを取得
    const prefectureParam = searchParams.get('prefecture_ids')

    const prefectureIds = useMemo(() => {
        if (prefectureParam === null) return []

        return [
            ...new Set(
                prefectureParam.split(',').map((id) =>
                    Number(id.trim()),
                ),
            ),
        ]
    }, [prefectureParam])

    // URLの都道府県IDを検証
    const isInvalidPrefectureIds =
        prefectureParam !== null &&
        (
            prefectureParam.split(',').some(
                (id) => !/^[1-9][0-9]*$/.test(id.trim()),
            ) ||
            prefectureIds.some(
                (id) => !Number.isSafeInteger(id) || id <= 0,
            ) ||
            prefectureIds.length > 47
        )

    // 検索条件の有無
    const hasSearchConditions =
        experienceIds.length > 0 || dogBreedParam !== null || prefectureParam !== null

    const toggleExperience = (id: string) => {
        setSelectedIds((prev) =>
          prev.includes(id) ? prev.filter((selectedId) => selectedId !== id) : [...prev, id]
        )  
    }
    // 体験カテゴリーによる再検索
    const handleSearch = () => {
        setSearchParams((prev) => {
            const nextParams = new URLSearchParams(prev)

            if (selectedIds.length > 0) {
                nextParams.set(
                    'experiences',
                    selectedIds.join(','),
                )
            } else {
                nextParams.delete('experiences')
            }

            nextParams.delete('page')

            return nextParams
        })
    }
    // 犬種・都道府県による再検索
    const handleSidebarSearch = () => {
        setSearchParams((prev) => {
            const nextParams = new URLSearchParams(prev)

            // 犬種検索条件
            if (selectedDogBreedIds.length > 0) {
                nextParams.set(
                    'dog_breed_ids',
                    selectedDogBreedIds.join(','),
                )
            } else {
                nextParams.delete('dog_breed_ids')
            }

            // 都道府県検索条件
            if (selectedPrefectureIds.length > 0) {
                nextParams.set(
                    'prefecture_ids',
                    selectedPrefectureIds.join(','),
                )
            } else {
                nextParams.delete('prefecture_ids')
            }

            nextParams.delete('page')

            return nextParams
        })
    }
    
    //IDと一致する体験カテゴリーを取得
    const [selectedIds, setSelectedIds] = useState<string[]>(experienceIds)
      useEffect(() => {
        setSelectedIds(experienceIds)
      }, [experienceIds])
    const selectedExperiences = experiences.filter((experience) =>
    experienceIds.includes(experience.id)
    )

    // 検索確定前の犬種選択状態
    const [selectedDogBreedIds, setSelectedDogBreedIds] =
        useState<number[]>(
            isInvalidDogBreedIds ? [] : dogBreedIds,
        )
    // 前回のURLの犬種パラメータ
    const [previousDogBreedParam, setPreviousDogBreedParam] =
        useState(dogBreedParam)

    // URLの犬種条件が変更された場合に選択状態を同期
    if (previousDogBreedParam !== dogBreedParam) {
        setPreviousDogBreedParam(dogBreedParam)
        setSelectedDogBreedIds(
            isInvalidDogBreedIds ? [] : dogBreedIds,
        )
    }

    // 検索条件として確定した犬種を取得
    const selectedDogBreeds = dogBreeds.filter((breed) =>
        dogBreedIds.includes(breed.id),
    )

    // 検索確定前の都道府県選択状態
    const [selectedPrefectureIds, setSelectedPrefectureIds] =
        useState<number[]>(
            isInvalidPrefectureIds ? [] : prefectureIds,
        )

    // 前回のURLの都道府県パラメータ
    const [previousPrefectureParam, setPreviousPrefectureParam] =
        useState(prefectureParam)

    // URLの都道府県条件が変更された場合に選択状態を同期
    if (previousPrefectureParam !== prefectureParam) {
        setPreviousPrefectureParam(prefectureParam)

        setSelectedPrefectureIds(
            isInvalidPrefectureIds ? [] : prefectureIds,
        )
    }

    // 検索条件として確定した都道府県を取得
    const selectedPrefectures = prefectures.filter((prefecture) =>
        prefectureIds.includes(prefecture.id),
    )

    // 公開済みの宿一覧を取得
    useEffect(() => {
        const controller = new AbortController()

        async function fetchHotels() {
            setIsLoading(true)
            setErrorMessage('')
                try {
                    if (isInvalidDogBreedIds) {
                        throw new Error(
                            '犬種IDの指定が正しくありません',
                        )
                    }
                    if (isInvalidPrefectureIds) {
                        throw new Error(
                            '都道府県IDの指定が正しくありません',
                        )
                    }

                    const response = await getPublicHotels(
                        {
                            page,
                            experiences: experienceIds,
                            dog_breed_ids: dogBreedIds,
                            prefecture_ids: prefectureIds,
                        },
                        controller.signal,
                    )

                if (controller.signal.aborted) {
                    return
                }

                setHotels(response.hotels)
                setPagination(response.pagination)
            } catch (error) {
                if (controller.signal.aborted) {
                    return
                }

                setHotels([])
                setPagination(null)

                setErrorMessage(
                    error instanceof Error
                        ? error.message
                        : '宿一覧の取得に失敗しました',
                )
            } finally {
                if (!controller.signal.aborted) {
                    setIsLoading(false)
                }
            }
        }

        void fetchHotels()

        return () => {
            controller.abort()
        }
    }, [page, experienceIds, dogBreedIds, prefectureIds, isInvalidDogBreedIds, isInvalidPrefectureIds, retryCount,])

    // 宿詳細ページに引き継ぐURLパラメータ
    const detailSearch = searchParams.toString()

    // ページ切り替え
    const handlePageChange = (nextPage: number) => {
        if (
            !pagination ||
            !Number.isSafeInteger(nextPage) ||
            nextPage < 1 ||
            nextPage > pagination.total_pages
        ) {
            return
        }

        setSearchParams((prev) => {
            const nextParams = new URLSearchParams(prev)

            if (nextPage === 1) {
                nextParams.delete('page')
            } else {
                nextParams.set('page', String(nextPage))
            }

            return nextParams
        })
    }

    return (
        <div className="min-h-screen bg-onevel-cream">
            <Header />

            <main className="mx-auto max-w-7xl px-6 py-12">
                <h1 className="mb-3 text-3xl font-bold text-green-800">
                    検索宿一覧
                </h1>

                {/* 選択した体験カテゴリー */}
                {selectedExperiences.length > 0 && (
                    <div className="mb-4 flex flex-wrap items-center gap-3">
                        <p className="mr-2 whitespace-nowrap text-gray-600">
                            選択した体験カテゴリー
                        </p>

                        {selectedExperiences.map((experience) => (
                            <span
                                key={experience.id}
                                className="rounded-full bg-green-100
                                        px-4 py-2 text-sm font-medium
                                        text-green-800"
                            >
                                {experience.name}
                            </span>
                        ))}
                    </div>
                )}

                {/* 選択した犬種 */}
                {selectedDogBreeds.length > 0 && (
                    <div className="mb-6 flex flex-wrap items-center gap-3">
                        <p className="mr-2 whitespace-nowrap text-gray-600">
                            選択した犬種
                        </p>

                        {selectedDogBreeds.map((breed) => (
                            <span
                                key={breed.id}
                                className="rounded-full bg-green-100
                                        px-4 py-2 text-sm font-medium
                                        text-green-800"
                            >
                                {breed.name}
                            </span>
                        ))}
                    </div>
                )}

                {/* 選択済み都道府県 */}
                {selectedPrefectures.length > 0 && (
                    <div className="mb-4 flex flex-wrap gap-2">
                        <p className="mr-2 whitespace-nowrap text-gray-600">
                            選択した都道府県
                        </p>
                        {selectedPrefectures.map((prefecture) => (
                            <span
                                key={prefecture.id}
                                className="rounded-full bg-green-100
                                        px-3 py-1 text-sm text-green-800"
                            >
                                {prefecture.name}
                            </span>
                        ))}
                    </div>
                )}

                <div className="grid grid-cols-1 gap-6 lg:grid-cols-[260px_minmax(0,1fr)]">
                    {/* 左側：検索サイドバー */}
                    <SearchSidebar
                        dogBreeds={dogBreeds}
                        selectedDogBreedIds={selectedDogBreedIds}
                        onDogBreedChange={setSelectedDogBreedIds}
                        isDogBreedsLoading={isDogBreedsLoading}
                        dogBreedsErrorMessage={dogBreedsErrorMessage}
                        onRetryDogBreeds={retryDogBreeds}
                        prefectures={prefectures}
                        selectedPrefectureIds={selectedPrefectureIds}
                        onPrefectureChange={setSelectedPrefectureIds}
                        isPrefecturesLoading={isPrefecturesLoading}
                        prefecturesErrorMessage={prefecturesErrorMessage}
                        onRetryPrefectures={retryPrefectures}
                        onSearch={handleSidebarSearch}/>

                    {/* 右側：宿一覧 */}
                    <div className="min-w-0">
                        <h2 className="mb-6 text-2xl font-bold text-green-800">
                            {hasSearchConditions ? '検索結果' : '公開済みの宿'}
                            {!isLoading && !errorMessage && pagination && (
                                <span>:{pagination.total_count}件</span>
                            )}
                        </h2>

                        {/* 宿一覧の表示 */}
                        {isLoading ? (
                            <div
                                role="status"
                                className="rounded-xl bg-white p-8 text-center text-gray-600"
                            >
                                宿情報を読み込んでいます...
                            </div>
                        ) : errorMessage ? (
                            <div
                                role="alert"
                                className="rounded-xl bg-white p-8 text-center"
                            >
                                <p className="text-red-600">
                                    {errorMessage}
                                </p>

                                <button
                                    type="button"
                                    onClick={() => setRetryCount((prev) => prev + 1)}
                                    className="mt-4 rounded-lg bg-green-700 px-6 py-2 text-white hover:bg-green-800"
                                >
                                    再取得する
                                </button>
                            </div>
                        ) : hotels.length === 0 ? (
                            <div className="rounded-xl bg-white p-8 text-center">
                                <p className="text-gray-600">
                                    {pagination?.total_count === 0
                                        ? hasSearchConditions
                                            ? '選択した検索条件に該当する宿はありません'
                                            : '現在掲載されている宿はありません'
                                        : 'このページに表示できる宿はありません'}
                                </p>

                                <Link
                                    to="/"
                                    className="mt-4 inline-block font-medium text-green-700 hover:underline"
                                >
                                    トップページに戻る
                                </Link>
                            </div>
                        ) : (
                            /* 宿の並び順 */
                            <div className="grid grid-cols-1 gap-6 ">
                                {hotels.map((hotel) => (
                                    <HotelCard
                                        key={hotel.id}
                                        hotel={hotel}
                                        search={detailSearch}
                                    />
                                ))}
                            </div>
                        )}
                        {/* ページネーション */}
                        {!isLoading && !errorMessage && pagination && (
                            pagination.total_pages > 0 && page > pagination.total_pages ? (
                                <div className="mt-8 text-center">
                                    <button
                                        type="button"
                                        onClick={() => handlePageChange(1)}
                                        className="rounded-lg bg-green-700 px-5 py-2 text-white hover:bg-green-800"
                                    >
                                        1ページ目に戻る
                                    </button>
                                </div>
                            ) : pagination.total_pages > 1 ? (
                                <nav
                                    aria-label="宿一覧のページ切り替え"
                                    className="mt-8 flex items-center justify-center gap-4"
                                >
                                    <button
                                        type="button"
                                        onClick={() => handlePageChange(page - 1)}
                                        disabled={page <= 1}
                                        className="rounded-lg bg-green-700 px-5 py-2 text-white hover:bg-green-800 disabled:cursor-not-allowed disabled:opacity-50"
                                    >
                                        前へ
                                    </button>

                                    <span className="text-sm font-medium text-gray-700">
                                        {page} / {pagination.total_pages} ページ
                                    </span>

                                    <button
                                        type="button"
                                        onClick={() => handlePageChange(page + 1)}
                                        disabled={page >= pagination.total_pages}
                                        className="rounded-lg bg-green-700 px-5 py-2 text-white hover:bg-green-800 disabled:cursor-not-allowed disabled:opacity-50"
                                    >
                                        次へ
                                    </button>
                                </nav>
                            ) : null
                        )}
                    </div>
                </div>

                {/*体験カテゴリーの再検索 */}
                    <div className="mx-auto mt-12 rounded-xl bg-white p-4 shadow-sm">
                        <h2 className="mb-4 text-center text-lg font-bold text-green-800">
                            体験カテゴリーを変更する
                        </h2>
                        
                        <div className="mb-6 grid grid-cols-1 gap-4 sm:grid-cols-3 lg:grid-cols-5">
                            {experiences.map((experience) => (
                                <label key={experience.id} className="flex cursor-pointer items-center justify-center gap-2">
                                    <input type="checkbox" checked={selectedIds.includes(experience.id)}
                                           onChange={() => toggleExperience(experience.id)}
                                           className="accent-green-700"
                                        />
                                    <span className="text-sm text-gray-700">
                                        {experience.name}
                                    </span>
                                </label>
                            ))}
                        </div>

                        <div className="flex justify-center">
                         <button type="button" onClick={handleSearch}
                                className="rounded-lg bg-green-700 px-5 py-2 font-medium text-white 
                                           hover:bg-green-800 disabled:cursor-not-allowed disabled:opacity-50">
                                            この条件で再検索
                         </button>
                        </div>
                    </div>
            </main>
        </div>
    )
}

export default SearchResultsPage
