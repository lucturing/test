events = nil
begin
  events =
    RawCardEvent.where("raw_response->'pos'->>'card_presence' = ?", 'true')
end
