import { useEffect, useState } from 'react'
import type { ReactNode } from 'react'

import { AuthContext } from './AuthContext'
import type { AuthContextType } from './AuthContext'

import type { AuthUser, LoginCredentials, LoginResponse, RegisterCredentials, RegisterResponse,}from '../types/auth'
import { login as loginApi, logout as logoutApi, getCurrentUser, register as registerApi,} from '../api/auth'

import { useNavigate, useLocation } from 'react-router'

//AuthProviderのpropsの型定義
type AuthProviderProps = {
    children: ReactNode
}

export function AuthProvider({ children }: AuthProviderProps) {
    const navigate = useNavigate()
    //認証状態の管理
    const [user, setUser] = useState<AuthUser | null>(null)
    const [isLoading, setIsLoading] = useState<boolean>(true)
    const [authError, setAuthError] = useState<string | null>(null)
    const [logoutLocationKey, setLogoutLocationKey] = useState<string | null>(null)
    const location = useLocation()
    const hasLoggedOut = logoutLocationKey !== null &&
          logoutLocationKey === location.key

    //アプリ起動時のログイン状態確認
    useEffect(() => {
        let active = true

        const initializeAuth = async () => {
            try {
                const currentUser = await getCurrentUser()

                if (active) {
                    setUser(currentUser)
                }
            } catch (error) {
                if (active) {
                    setAuthError(
                        error instanceof Error
                        ? error.message
                        : 'ログイン状態の確認に失敗しました'
                    )
                }
            } finally {
                if (active) {
                    setIsLoading(false)
                }
            }
        }
        void initializeAuth()

        return () => {
            active = false
        }
    }, [])

    //ログイン処理
    const login = async (credentials: LoginCredentials): Promise<LoginResponse> => {
        const data = await loginApi(credentials)

        setLogoutLocationKey(null)
        setUser(data.user)
        setAuthError(null)

        return data
    }
    // 新規会員登録
    const register = async (
        credentials: RegisterCredentials
    ): Promise<RegisterResponse> => {
        const data = await registerApi(credentials)

        setLogoutLocationKey(null)
        setUser(data.user)
        setAuthError(null)

        return data
    }

    //ログアウト処理
    const logout = async (): Promise<void> => {
        await logoutApi()

        setLogoutLocationKey(location.key)
        setUser(null)
        setAuthError(null)

        navigate('/', { replace: true })

    }

    //ユーザー情報の再取得
    const refreshUser = async (): Promise<void> => {
        setIsLoading(true)
        setAuthError(null)

        try {
            const currentUser = await getCurrentUser()
            setUser(currentUser)
        } catch (error) {
            setAuthError(
                error instanceof Error
                ? error.message: 'ログイン状態の確認に失敗しました'
            )
        } finally {
            setIsLoading(false)
        }
    }

    //認証情報の共有
    const value: AuthContextType = {
        user,
        isAuthenticated: user !== null,
        isAdmin: user?.role === 'admin',
        isLoading,
        authError,
        hasLoggedOut,
        login,
        register,
        logout,
        refreshUser,
    }

    return (
        <AuthContext.Provider value={value}>
            {children}
        </AuthContext.Provider>
    )
}