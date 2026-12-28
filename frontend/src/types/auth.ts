// ユーザーの権限
export type UserRole = 'member' | 'operator' | 'admin'

// ログインユーザーの情報
export type AuthUser = {
    id: number
    name: string
    email: string
    role: UserRole
}

// ログイン時の入力データ
export type LoginCredentials = {
    email: string
    password: string
}

//ログイン成功時のレスポンス
export type LoginResponse = {
    message: string
    user: AuthUser
}

// ログイン状態確認時のレスポンス
export type MeResponse = {
    user: AuthUser
}

// ログアウト成功時のレスポンス
export type LogoutResponse = {
    message: string
}

//CSRFトークン取得時のレスポンス
export type CsrfResponse = {
    csrf_token: string
}

// APIエラー時のレスポンス
export type ApiErrorResponse = {
    error: string
}

export type RegisterCredentials = {
    name: string
    email: string
    password: string
    password_confirmation: string
}

export type RegisterResponse = {
    message: string
    user: AuthUser
}

export type RegisterFieldError = {
    field: string
    message: string
}

export type RegisterErrorResponse = {
    error: string
    errors?: RegisterFieldError[]
}