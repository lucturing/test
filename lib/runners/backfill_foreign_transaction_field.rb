events = nil
begin
  events =
    RawCardEvent
      .where("raw_response->'networkdata'->'pos'->>'card_presence' = ?", 'true')
      .where("raw_response->'merchant'->'address'->>'country' != ?", 'USA')
      .where(
        "raw_response->'networkdata'->'card_acceptor'->>'country_code' != ?",
        '840'
      )
  nil
end
