import { request, type ApiResponse } from "./client";

interface AuthResponse {
  user: {
    id: string;
    name: string;
    email: string;
    hasOnboarded: boolean;
    monthlyIncome: number;
  };
  token: string;
}

export async function registerUser(
  name: string,
  email: string,
  password: string
): Promise<ApiResponse<AuthResponse>> {
  return request<AuthResponse>("/auth/register", {
    method: "POST",
    body: JSON.stringify({ name, email, password }),
  });
}

export async function loginUser(
  email: string,
  password: string
): Promise<ApiResponse<AuthResponse>> {
  return request<AuthResponse>("/auth/login", {
    method: "POST",
    body: JSON.stringify({ email, password }),
  });
}

export async function getProfile(): Promise<ApiResponse<AuthResponse["user"]>> {
  return request<AuthResponse["user"]>("/auth/profile");
}
