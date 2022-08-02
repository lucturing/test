User
  .joins(:bills)
  .where(bills: { deleted_at: nil })
  .update_all("seen_ftes = seen_ftes || ARRAY['billReserveSetup']::TEXT[]")
