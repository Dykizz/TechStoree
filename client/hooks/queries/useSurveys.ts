import { useQuery } from "@tanstack/react-query";
import { surveyKeys } from "@/lib/query-keys/survey.keys";
import { fetchSurveysApi } from "@/lib/surveys-api";

export function useSurveys(
  enabled = true,
  options?: {
    refetchInterval?: number;
    refetchOnWindowFocus?: boolean;
  }
) {
  return useQuery({
    queryKey: surveyKeys.lists(),
    queryFn: fetchSurveysApi,
    enabled,
    staleTime: 3 * 60 * 1000,
    refetchInterval: options?.refetchInterval,
    refetchOnWindowFocus: options?.refetchOnWindowFocus,
  });
}

