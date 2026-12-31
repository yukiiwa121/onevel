import { useEffect, useState } from 'react'
import type { SpotListItem } from '../../../types/spot'
import type { HotelFormErrors } from '../../../types/hotel'
import { getAdminSpots } from '../../../api/spots'
import SpotCategoryIcon from '../../common/SpotCategoryIcon'
import FieldError from './FieldError'

type SpotSectionProps = {
    selectedSpotIds: number[]
    onChange: (spotIds: number[]) => void
    errors: HotelFormErrors
}

function SpotSection({
    selectedSpotIds,
    onChange,
    errors,
}: SpotSectionProps) {
    const [spots, setSpots] = useState<SpotListItem[]>([])
    const [keyword, setKeyword] = useState('')
    const [isLoading, setIsLoading] = useState(true)
    const [errorMessage, setErrorMessage] = useState('')
    const [retryCount, setRetryCount] = useState(0)

    const spotErrors = errors['hotel.spot_ids']

    // 周辺スポット一覧を取得
    useEffect(() => {
        const controller = new AbortController()

        async function loadSpots() {
            try {
                const firstPage = await getAdminSpots(
                    { page: 1 },
                    controller.signal,
                )

                const allSpots = [...firstPage.spots]

                // 2ページ目以降も取得
                for (
                    let page = 2;
                    page <= firstPage.pagination.total_pages;
                    page++
                ) {
                    const response = await getAdminSpots(
                        { page },
                        controller.signal,
                    )

                    allSpots.push(...response.spots)
                }

                if (controller.signal.aborted) return

                // 重複したスポットを除外
                const uniqueSpots = [
                    ...new Map(
                        allSpots.map((spot) => [spot.id, spot]),
                    ).values(),
                ]

                setSpots(uniqueSpots)
            } catch (error) {
                if (controller.signal.aborted) return

                setErrorMessage(
                    error instanceof Error
                        ? error.message
                        : '周辺スポットの取得に失敗しました',
                )
            } finally {
                if (!controller.signal.aborted) {
                    setIsLoading(false)
                }
            }
        }

        void loadSpots()

        return () => controller.abort()
    }, [retryCount])

    function handleRetry() {
        setIsLoading(true)
        setErrorMessage('')
        setRetryCount((prev) => prev + 1)
    }

    // スポットの選択・解除
    function toggleSpot(spot: SpotListItem) {
        if (selectedSpotIds.includes(spot.id)) {
            onChange(
                selectedSpotIds.filter((id) => id !== spot.id),
            )

            return
        }

        // 非公開スポットの新規選択を防止
        if (!spot.published) return

        onChange([...selectedSpotIds, spot.id])
    }

    const normalizedKeyword = keyword.trim().toLowerCase()

    // 公開済み、または関連付け済みのスポットを表示
    const filteredSpots = spots.filter((spot) =>
        (
            spot.published ||
            selectedSpotIds.includes(spot.id)
        ) &&
        spot.name.toLowerCase().includes(normalizedKeyword),
    )

    // 一覧から取得できなかった関連付け済みID
    const unavailableSpotIds = selectedSpotIds.filter(
        (id) => !spots.some((spot) => spot.id === id),
    )

    return (
        <section
            id="hotel-spot-section"
            tabIndex={-1}
            aria-labelledby="spot-heading"
            className="rounded-xl bg-white p-6 shadow-sm"
        >
            <h2
                id="spot-heading"
                className="mb-4 border-b border-gray-200
                           pb-4 text-xl font-bold text-green-800"
            >
                周辺スポット
            </h2>

            <p className="mb-4 text-sm text-gray-600">
                宿の詳細画面に掲載する周辺スポットを
                選択してください。
            </p>

            <FieldError
                id="hotel-spot-error"
                messages={spotErrors}
            />

            <div className="mb-3 flex items-center
                            justify-between gap-2">
                <label
                    htmlFor="hotel-spot-search"
                    className="text-sm font-medium text-gray-700"
                >
                    スポット名で検索
                </label>

                <span
                    aria-live="polite"
                    className="text-sm font-medium text-green-700"
                >
                    {selectedSpotIds.length}件 選択中
                </span>
            </div>

            <input
                id="hotel-spot-search"
                type="search"
                value={keyword}
                onChange={(event) =>
                    setKeyword(event.target.value)
                }
                placeholder="スポット名を入力してください"
                className="mb-4 w-full rounded-lg border
                           border-gray-300 bg-white px-4 py-3
                           text-gray-800 focus:border-green-600
                           focus:outline-none focus:ring-1
                           focus:ring-green-600"
            />

            {isLoading ? (
                <p
                    role="status"
                    className="py-4 text-center text-sm text-gray-500"
                >
                    周辺スポットを取得しています...
                </p>
            ) : errorMessage !== '' ? (
                <div role="alert" className="rounded-lg bg-red-50 p-4">
                    <p className="text-sm text-red-700">
                        {errorMessage}
                    </p>

                    <button
                        type="button"
                        onClick={handleRetry}
                        className="mt-2 text-sm font-medium
                                   text-green-700 hover:underline"
                    >
                        再試行
                    </button>
                </div>
            ) : (
                <>
                    <div className="max-h-80 overflow-y-auto
                                    rounded-lg border border-gray-200">

                        {filteredSpots.length === 0 ? (
                            <p className="p-4 text-center
                                          text-sm text-gray-500">
                                該当するスポットがありません
                            </p>
                        ) : (
                            filteredSpots.map((spot) => {
                                const isSelected =
                                    selectedSpotIds.includes(spot.id)

                                return (
                                    <label
                                        key={spot.id}
                                        className={`flex cursor-pointer
                                            items-center gap-3 border-b
                                            border-gray-200 p-4
                                            last:border-b-0 ${
                                                isSelected
                                                    ? 'bg-green-50'
                                                    : 'bg-white hover:bg-gray-50'
                                            }`}
                                    >
                                        <input
                                            type="checkbox"
                                            checked={isSelected}
                                            onChange={() =>
                                                toggleSpot(spot)
                                            }
                                            className="h-5 w-5 shrink-0
                                                       cursor-pointer
                                                       accent-green-600
                                                       scheme-light"
                                        />

                                        <SpotCategoryIcon
                                            icon={spot.spot_category.icon}
                                            color={spot.spot_category.color}
                                            size={24}
                                        />

                                        <div className="min-w-0 flex-1">
                                            <p className="font-medium
                                                          text-gray-800">
                                                {spot.name}
                                            </p>

                                            <p className="text-xs text-gray-500">
                                                {spot.prefecture_name}
                                                {' / '}
                                                {spot.spot_category.name}
                                            </p>
                                        </div>

                                        {!spot.published && (
                                            <span className="shrink-0
                                                             rounded bg-gray-100
                                                             px-2 py-1 text-xs
                                                             text-gray-600">
                                                非公開
                                            </span>
                                        )}
                                    </label>
                                )
                            })
                        )}
                    </div>

                    {unavailableSpotIds.length > 0 && (
                        <div className="mt-4 rounded-lg
                                        bg-amber-50 p-4">
                            <p className="mb-2 text-sm text-amber-800">
                                一覧から取得できなかった
                                関連付け済みスポットがあります。
                            </p>

                            {unavailableSpotIds.map((id) => (
                                <label
                                    key={id}
                                    className="flex items-center
                                               gap-3 py-2 text-sm"
                                >
                                    <input
                                        type="checkbox"
                                        checked
                                        onChange={() =>
                                            onChange(
                                                selectedSpotIds.filter(
                                                    (spotId) => spotId !== id,
                                                ),
                                            )
                                        }
                                        className="h-5 w-5 accent-green-600"
                                    />

                                    スポットID：{id}
                                </label>
                            ))}
                        </div>
                    )}
                </>
            )}

            <p className="mt-3 text-xs text-gray-500">
                公開済みの周辺スポットが、宿詳細画面の
                「基本情報とFAQ」に表示されます。
            </p>
        </section>
    )
}

export default SpotSection