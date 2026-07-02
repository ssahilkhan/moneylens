const API_BASE = "https://moneylens-web.onrender.com/api";

interface ApiResponse<T = unknown> {
  data?: T;
  error?: string;
  token?: string;
}

async function request<T = unknown>(
  endpoint: string,
  options: RequestInit = {}
): Promise<ApiResponse<T>> {
  try {
    const token =
      typeof window !== "undefined" ? localStorage.getItem("token") : null;

    const headers: Record<string, string> = {
      "Content-Type": "application/json",
      ...(options.headers as Record<string, string>),
    };

    if (token) {
      headers["Authorization"] = `Bearer ${token}`;
    }

    const res = await fetch(`${API_BASE}${endpoint}`, {
      ...options,
      headers,
    });

    const json = await res.json();

    if (!res.ok) {
      return { error: json.error || json.message || "Something went wrong" };
    }

    return { data: json as T, token: json.token };
  } catch (err) {
    return {
      error:
        err instanceof Error
          ? err.message
          : "Network error. Please check your connection.",
    };
  }
}

export { API_BASE, request };
export type { ApiResponse };
