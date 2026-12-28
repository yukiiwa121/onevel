import { useEffect, useState } from 'react'
import { getPrefectures } from '../api/masters'
import type { Prefecture } from '../types/master'

export function usePrefectures() {
    const [prefectures, setPrefectures] = useState<Prefecture[]>([])
    const [isLoading, setIsLoading] = useState(true)
    const [errorMessage, setErrorMessage] = useState('')
    const [retryCount, setRetryCount] = useState(0)

    useEffect(() => {
        const controller = new AbortController()

        async function fetchPrefectures() {
            setIsLoading(true)
            setErrorMessage('')

            try {
                const response = await getPrefectures(
                    controller.signal,
                )

                if (controller.signal.aborted) return

                setPrefectures(response)
            } catch (error) {
                if (controller.signal.aborted) return

                setPrefectures([])

                setErrorMessage(
                    error instanceof Error
                        ? error.message
                        : '都道府県一覧の取得に失敗しました',
                )
            } finally {
                if (!controller.signal.aborted) {
                    setIsLoading(false)
                }
            }
        }

        void fetchPrefectures()

        return () => {
            controller.abort()
        }
    }, [retryCount])

    function retry() {
        setRetryCount((prev) => prev + 1)
    }

    return {
        prefectures,
        isLoading,
        errorMessage,
        retry,
    }
}