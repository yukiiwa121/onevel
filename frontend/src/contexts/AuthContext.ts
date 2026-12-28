import { createContext } from 'react'

import type {
    AuthUser,
    LoginCredentials,
    LoginResponse,
    RegisterCredentials,
    RegisterResponse,
} from '../types/auth'

//共通認証状態の型定義
export type AuthContextType = {
    user: AuthUser | null
    isAuthenticated: boolean
    isAdmin: boolean
    isLoading: boolean
    authError: string | null
    hasLoggedOut: boolean

    login: (credentials: LoginCredentials) => Promise<LoginResponse>
    register: (credentials: RegisterCredentials) => Promise<RegisterResponse>
    logout: () => Promise<void>
    refreshUser: () => Promise<void>
}

// 認証情報を共有するContext
export const AuthContext =
createContext<AuthContextType | undefined>(undefined)
