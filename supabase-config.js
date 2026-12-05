// Supabase 연결 정보 (Project Settings → API).
// URL과 anon(publishable) 키는 브라우저에 공개돼도 되는 값이에요. service_role / secret 키는 절대 여기에 넣지 마세요.
window.SUPABASE_URL = "https://egtouehntsjquhayofyh.supabase.co";
window.SUPABASE_KEY = "sb_publishable_WJ44sg1gPLylOTvA58LC0A_lILIhxAD";

// 둘 다 채워져 있을 때만 클라이언트를 만들어요. 비어 있으면 각 페이지는 예전처럼 혼자 동작해요.
window.getSupabase = (() => {
  let client = null;
  return () => {
    if (client) return client;
    if (!window.SUPABASE_URL || !window.SUPABASE_KEY || !window.supabase) return null;
    client = window.supabase.createClient(window.SUPABASE_URL, window.SUPABASE_KEY, { auth: { persistSession: false } });
    return client;
  };
})();
