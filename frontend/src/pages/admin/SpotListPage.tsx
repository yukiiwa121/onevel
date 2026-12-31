import { useEffect, useState } from 'react'
import type { FormEvent } from 'react'
import { Link } from 'react-router'
import Header from '../../components/common/Header'
import { getAdminSpots, SpotApiError } from '../../api/spots'
import { useAuth } from '../../hooks/useAuth'
import type {
    SpotListItem,
    SpotPagination,
    SpotSearchParams,
} from '../../types/spot'
import SpotCategoryIcon from '../../components/common/SpotCategoryIcon'

// 最終更新日時を日本時間で表示
function formatUpdatedAt(value: string): string {
    const date = new Date(value)

    if (Number.isNaN(date.getTime())) {
        return '—'
    }

    return new Intl.DateTimeFormat('ja-JP', {
        timeZone: 'Asia/Tokyo',
        year: 'numeric',
        month: '2-digit',
        day: '2-digit',
        hour: '2-digit',
        minute: '2-digit',
        hourCycle: 'h23',
    }).format(date)
}

function SpotListPage() {
    const { refreshUser } = useAuth()

    // 周辺スポット一覧・ページネーション
    const [spots, setSpots] =
        useState<SpotListItem[]>([])

    const [pagination, setPagination] =
        useState<SpotPagination | null>(null)

    //入力中の検索条件
    const [keyword, setKeyword] = useState('')

    const [published, setPublished] = useState<'' | 'true' | 'false' >('')

    // APIに送信する検索条件
    const [searchParams, setSearchParams] =
        useState<SpotSearchParams>({ page: 1 })

    // 読み込み・エラー管理
    const [isLoading, setIsLoading] = useState(true)

    const [errorMessage, setErrorMessage] =
        useState<string | null>(null)

    const [errorStatus, setErrorStatus] =
        useState<number | null>(null)

    const [retryCount, setRetryCount] = useState(0)

    const isUnauthorized = errorStatus === 401
    const isForbidden = errorStatus === 403
    const isAuthError = isUnauthorized || isForbidden

    // 現在表示しているスポットの範囲
    const firstItemNumber =
        pagination && spots.length > 0
            ? (pagination.current_page - 1) *
                pagination.per_page + 1
            : 0

    const lastItemNumber =
        spots.length > 0
            ? firstItemNumber + spots.length - 1
            : 0

    // 周辺スポット一覧の取得
    useEffect(() => {
        const controller = new AbortController()

        async function loadSpots() {
            try {
                const data = await getAdminSpots(
                    searchParams,
                    controller.signal,
                )

                if (controller.signal.aborted) return

                setSpots(data.spots)
                setPagination(data.pagination)

            } catch (error) {
                if (controller.signal.aborted) return

                setSpots([])
                setPagination(null)

                if (error instanceof SpotApiError) {
                    setErrorStatus(error.status)

                    if (error.status === 401) {
                        setErrorMessage(
                            'セッションの有効期限が切れた可能性があります',
                        )
                    } else if (error.status === 403) {
                        setErrorMessage(
                            'この操作を行う権限がありません',
                        )
                    } else {
                        setErrorMessage(error.message)
                    }

                    return
                }

                setErrorStatus(null)

                setErrorMessage(
                    error instanceof Error
                        ? error.message
                        : '周辺スポット一覧の取得に失敗しました',
                )
            } finally {
                if (!controller.signal.aborted) {
                    setIsLoading(false)
                }
            }
        }

        void loadSpots()

        return () => {
            controller.abort()
        }
    }, [searchParams, retryCount])

    // 周辺スポット一覧の取得準備
    function prepareSpotSearch() {
        setIsLoading(true)
        setErrorMessage(null)
        setErrorStatus(null)
        setSpots([])
        setPagination(null)
    }

    // スポット名・公開状態による検索
    function handleSearch(event: FormEvent<HTMLFormElement>) {
        event.preventDefault()

        if (isLoading || isAuthError) return

        prepareSpotSearch()

        setSearchParams({
            keyword: keyword.trim() || undefined,
            published: published || undefined,
            page: 1,
        })
    }

    // 検索条件のクリア
    function handleClearSearch() {
        if (isLoading || isAuthError) return

        setKeyword('')
        setPublished('')

        prepareSpotSearch()

        setSearchParams({
            page: 1,
        })
    }

    // ページの切り替え
    function handlePageChange(page: number) {
        if (isLoading || isAuthError || !pagination) return

        if (
            !Number.isSafeInteger(page) ||
            page < 1 ||
            page > pagination.total_pages ||
            page === pagination.current_page
        ) {
            return
        }

        prepareSpotSearch()

        setSearchParams((prev) => ({
            ...prev,
            page,
        }))
    }

    // 周辺スポット一覧の再取得
    function handleRetry() {
        if (isLoading || isAuthError) return

       prepareSpotSearch()

       setRetryCount((prev) => prev + 1)
    }

    // 認証状態・管理者権限の再確認
    async function handleAuthRetry() {
        if (isLoading || !isAuthError) return

        await refreshUser()
    }

    return (
        <div className="flex min-h-svh flex-col bg-onevel-cream">
            <Header />

            <main className="mx-auto w-full max-w-7xl flex-1
                            px-4 py-8 sm:px-6 lg:px-8 lg:py-12">

                {/* パンくずリスト */}
                <nav
                    aria-label="パンくずリスト"
                    className="mb-6 flex flex-wrap items-center
                               gap-2 text-sm text-gray-600"
                >
                    <Link
                        to="/admin/dashboard"
                        className="text-green-700 hover:underline"
                    >
                        管理者ダッシュボード
                    </Link>

                    <span aria-hidden="true">/</span>

                    <span aria-current="page">
                        周辺スポット一覧
                    </span>
                </nav>

                {/* ページタイトル */}
                <div className="mb-8 flex flex-wrap items-center
                                justify-between gap-4">
                    <div>
                        <h1 className="mb-2 text-2xl font-bold
                                    text-green-800 sm:text-3xl">
                            周辺スポット一覧
                        </h1>

                        <p className="text-sm text-gray-600 sm:text-base">
                            登録済みの周辺スポットを検索・管理できます。
                        </p>
                    </div>

                    <Link
                        to="/admin/spots/new"
                        className="inline-flex rounded-lg bg-green-700
                                px-5 py-3 font-medium text-white
                                hover:bg-green-800"
                    >
                        ＋ 新規登録
                    </Link>
                </div>
                {/* 検索フォーム */}
                <section
                    aria-label="スポットの検索条件"
                    className="mb-6 rounded-xl bg-white p-4
                            shadow-sm sm:p-6"
                >
                    <form onSubmit={handleSearch}>
                        <div className="grid grid-cols-1 gap-4
                                        sm:grid-cols-2">

                            {/* スポット名検索 */}
                            <div>
                                <label
                                    htmlFor="spot-keyword"
                                    className="mb-2 block text-sm
                                            font-medium text-gray-700"
                                >
                                    スポット名
                                </label>

                                <input
                                    id="spot-keyword"
                                    type="search"
                                    value={keyword}
                                    onChange={(event) =>
                                        setKeyword(event.target.value)
                                    }
                                    placeholder="スポット名を入力"
                                    disabled={isLoading || isAuthError}
                                    className="w-full rounded-lg border
                                            border-gray-300 px-4 py-3
                                            text-gray-800
                                            focus:border-green-700
                                            focus:outline-none
                                            focus:ring-2 focus:ring-green-200
                                            disabled:bg-gray-100"
                                />
                            </div>

                            {/* 公開状態 */}
                            <div>
                                <label
                                    htmlFor="spot-published"
                                    className="mb-2 block text-sm
                                            font-medium text-gray-700"
                                >
                                    公開状態
                                </label>

                                <select
                                    id="spot-published"
                                    value={published}
                                    onChange={(event) => {
                                        const value = event.target.value

                                        if (
                                            value === '' ||
                                            value === 'true' ||
                                            value === 'false'
                                        ) {
                                            setPublished(value)
                                        }
                                    }}
                                    disabled={isLoading || isAuthError}
                                    className="w-full rounded-lg border
                                            border-gray-300 bg-white
                                            px-4 py-3 text-gray-800
                                            focus:border-green-700
                                            focus:outline-none
                                            focus:ring-2 focus:ring-green-200
                                            disabled:bg-gray-100"
                                >
                                    <option value="">すべて</option>
                                    <option value="true">公開中</option>
                                    <option value="false">非公開</option>
                                </select>
                            </div>
                        </div>

                        {/* 検索・クリアボタン */}
                        <div className="mt-4 flex flex-wrap gap-3">
                            <button
                                type="submit"
                                disabled={isLoading || isAuthError}
                                className="rounded-lg bg-green-700
                                        px-6 py-3 font-medium text-white
                                        hover:bg-green-800
                                        focus-visible:outline-2
                                        focus-visible:outline-offset-2
                                        focus-visible:outline-green-700
                                        disabled:cursor-not-allowed
                                        disabled:opacity-50"
                            >
                                検索する
                            </button>

                            <button
                                type="button"
                                onClick={handleClearSearch}
                                disabled={isLoading || isAuthError}
                                className="rounded-lg border border-gray-300
                                        bg-white px-6 py-3 font-medium
                                        text-gray-700 hover:bg-gray-50
                                        focus-visible:outline-2
                                        focus-visible:outline-offset-2
                                        focus-visible:outline-green-700
                                        disabled:cursor-not-allowed
                                        disabled:opacity-50"
                            >
                                条件をクリア
                            </button>
                        </div>
                    </form>
                </section>

                {/* ローディング表示 */}
                {isLoading && (
                    <section
                        role="status"
                        aria-live="polite"
                        className="rounded-xl bg-white p-6 shadow-sm"
                    >
                        <p className="text-center text-gray-600">
                            周辺スポット一覧を取得しています...
                        </p>
                    </section>
                )}

                {/* エラー表示 */}
                {!isLoading && errorMessage && (
                    <section className="rounded-xl border
                                        border-red-200 bg-red-50 p-6">

                        <h2 className="mb-2 font-bold text-red-800">
                            {isUnauthorized
                                ? 'ログイン状態を確認できませんでした'
                                : isForbidden
                                    ? '管理者権限を確認できませんでした'
                                    : '周辺スポット一覧の取得に失敗しました'}
                        </h2>

                        <p
                            role="alert"
                            className="mb-4 text-sm text-red-700"
                        >
                            {errorMessage}
                        </p>

                        <button
                            type="button"
                            onClick={() => {
                                if (isAuthError) {
                                    void handleAuthRetry()
                                } else {
                                    handleRetry()
                                }
                            }}
                            className="rounded-lg bg-green-700
                                       px-6 py-3 font-medium text-white
                                       hover:bg-green-800"
                        >
                            {isAuthError
                                ? '認証状態を再確認'
                                : '再取得する'}
                        </button>
                    </section>
                )}

                {/* 周辺スポット一覧の表示 */}
                {!isLoading && !errorMessage && pagination && (
                    <section
                        aria-label="登録済み周辺スポット一覧"
                        className="rounded-xl bg-white p-4 shadow-sm sm:p-6"
                    >
                        <p
                            role="status"
                            className="mb-4 text-sm text-gray-600"
                        >
                            該当件数：{pagination.total_count}件
                        </p>

                        {spots.length === 0 ? (
                            <p className="py-8 text-center text-gray-600">
                                該当する周辺スポットがありません。
                            </p>
                        ) : (
                            <div
                                role="region"
                                aria-label="周辺スポット一覧テーブル"
                                tabIndex={0}
                                className="overflow-x-auto rounded-lg
                                        border border-gray-200
                                        focus-visible:outline-2
                                        focus-visible:outline-green-700"
                            >
                                <table className="w-full min-w-[800px]
                                                border-collapse text-left text-sm">

                                    {/* テーブルヘッダー */}
                                    <thead className="bg-green-50 text-green-800">
                                        <tr>
                                            {/* スポット名・カテゴリー */}
                                            <th
                                                scope="col"
                                                className="px-4 py-3 font-medium"
                                            >
                                                スポット名・カテゴリー
                                            </th>
                                            <th
                                                scope="col"
                                                className="whitespace-nowrap
                                                        px-4 py-3 font-medium"
                                            >
                                                都道府県
                                            </th>

                                            <th
                                                scope="col"
                                                className="whitespace-nowrap
                                                        px-4 py-3 font-medium"
                                            >
                                                公開状態
                                            </th>

                                            <th
                                                scope="col"
                                                className="whitespace-nowrap
                                                        px-4 py-3 font-medium"
                                            >
                                                最終更新日時
                                            </th>

                                            <th
                                                scope="col"
                                                className="whitespace-nowrap
                                                        px-4 py-3 font-medium"
                                            >
                                                操作
                                            </th>
                                        </tr>
                                    </thead>

                                    {/* テーブル本体 */}
                                    <tbody className="divide-y divide-gray-200">
                                        {spots.map((spot) => (
                                            <tr
                                                key={spot.id}
                                                className="hover:bg-gray-50"
                                            >
                                                {/* スポット名・カテゴリー */}
                                                <th
                                                    scope="row"
                                                    className="min-w-[220px] px-4 py-4 font-normal"
                                                >
                                                    <div className="flex items-center gap-3">
                                                        <SpotCategoryIcon
                                                            icon={spot.spot_category.icon}
                                                            color={spot.spot_category.color}
                                                            size={24}
                                                            className="shrink-0"
                                                        />

                                                        <div className="min-w-0">
                                                            <p className="font-medium break-words
                                                                        text-gray-800">
                                                                {spot.name}
                                                            </p>

                                                            <p className="mt-1 text-xs break-words
                                                                        text-gray-500">
                                                                {spot.spot_category.name}
                                                            </p>
                                                        </div>
                                                    </div>
                                                </th>

                                                {/* 都道府県 */}
                                                <td className="whitespace-nowrap
                                                            px-4 py-4 text-gray-700">
                                                    {spot.prefecture_name}
                                                </td>

                                                {/* 公開状態 */}
                                                <td className="whitespace-nowrap px-4 py-4">
                                                    <span
                                                        className={`inline-flex
                                                            rounded-full px-3 py-1
                                                            text-xs font-medium ${
                                                                spot.published
                                                                    ? 'bg-green-100 text-green-800'
                                                                    : 'bg-gray-100 text-gray-700'
                                                            }`}
                                                    >
                                                        {spot.published
                                                            ? '公開中'
                                                            : '非公開'}
                                                    </span>
                                                </td>

                                                {/* 最終更新日時 */}
                                                <td className="whitespace-nowrap
                                                            px-4 py-4 text-gray-600">
                                                    {formatUpdatedAt(spot.updated_at)}
                                                </td>

                                                {/* 詳細画面へのリンク */}
                                                <td className="whitespace-nowrap px-4 py-4">
                                                    <Link
                                                        to={`/admin/spots/${spot.id}/edit`}
                                                        aria-label={`${spot.name}の編集`}
                                                        className="inline-flex rounded-lg
                                                                border border-green-700
                                                                px-4 py-2 font-medium
                                                                text-green-700
                                                                hover:bg-green-50
                                                                focus-visible:outline-2
                                                                focus-visible:outline-offset-2
                                                                focus-visible:outline-green-700"
                                                    >
                                                        編集
                                                    </Link>
                                                </td>
                                            </tr>
                                        ))}
                                    </tbody>
                                </table>
                            </div>
                        )}
                        {/* ページネーション */}
                        {pagination.total_pages > 1 && (
                            <nav
                                aria-label="周辺スポット一覧のページ切り替え"
                                className="mt-6 border-t border-gray-200 pt-6"
                            >
                                <p className="mb-4 text-center text-sm text-gray-600">
                                    全{pagination.total_count}件中
                                    {firstItemNumber}〜{lastItemNumber}件を表示
                                </p>

                                <div className="flex flex-wrap items-center
                                                justify-center gap-4">

                                    {/* 前のページ */}
                                    <button
                                        type="button"
                                        onClick={() =>
                                            handlePageChange(
                                                pagination.current_page - 1,
                                            )
                                        }
                                        disabled={
                                            isLoading ||
                                            pagination.current_page <= 1
                                        }
                                        className="rounded-lg border border-gray-300
                                                bg-white px-4 py-2 text-sm
                                                font-medium text-gray-700
                                                hover:bg-green-50
                                                focus-visible:outline-2
                                                focus-visible:outline-offset-2
                                                focus-visible:outline-green-700
                                                disabled:cursor-not-allowed
                                                disabled:opacity-50"
                                    >
                                        前へ
                                    </button>

                                    {/* 現在のページ */}
                                    <span
                                        aria-live="polite"
                                        className="text-sm font-medium text-gray-700"
                                    >
                                        {pagination.current_page}
                                        {' / '}
                                        {pagination.total_pages}
                                    </span>

                                    {/* 次のページ */}
                                    <button
                                        type="button"
                                        onClick={() =>
                                            handlePageChange(
                                                pagination.current_page + 1,
                                            )
                                        }
                                        disabled={
                                            isLoading ||
                                            pagination.current_page >=
                                                pagination.total_pages
                                        }
                                        className="rounded-lg border border-gray-300
                                                bg-white px-4 py-2 text-sm
                                                font-medium text-gray-700
                                                hover:bg-green-50
                                                focus-visible:outline-2
                                                focus-visible:outline-offset-2
                                                focus-visible:outline-green-700
                                                disabled:cursor-not-allowed
                                                disabled:opacity-50"
                                    >
                                        次へ
                                    </button>
                                </div>
                            </nav>
                        )}
                    </section>
                )}
            </main>
        </div>
    )
}

export default SpotListPage