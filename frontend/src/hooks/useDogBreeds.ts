import { useEffect, useState } from 'react'
import { getDogBreeds } from '../api/masters'
import type { DogBreed } from '../types/master'

export function useDogBreeds() {
    const [dogBreeds, setDogBreeds] = useState<DogBreed[]>([])
    const [isLoading, setIsLoading] = useState(true)
    const [errorMessage, setErrorMessage] = useState('')
    const [retryCount, setRetryCount] = useState(0)

    useEffect(() => {
        const controller = new AbortController()

        async function fetchDogBreeds() {
            setIsLoading(true)
            setErrorMessage('')

            try {
                const response = await getDogBreeds(
                    controller.signal,
                )

                if (controller.signal.aborted) return

                setDogBreeds(response)
            } catch (error) {
                if (controller.signal.aborted) return

                setDogBreeds([])

                setErrorMessage(
                    error instanceof Error
                        ? error.message
                        : '犬種一覧の取得に失敗しました',
                )
            } finally {
                if (!controller.signal.aborted) {
                    setIsLoading(false)
                }
            }
        }

        void fetchDogBreeds()

        return () => {
            controller.abort()
        }
    }, [retryCount])

    function retry() {
        setRetryCount((prev) => prev + 1)
    }

    return {
        dogBreeds,
        isLoading,
        errorMessage,
        retry,
    }
}