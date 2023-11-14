class BackfillPinPresentOnTraces < ActiveRecord::Migration[7.0]
  def change
    Trace.update_all(
      <<~SQL
      pin_present = (
        SELECT COUNT(*) > 0
        FROM card_events
        WHERE card_events.trace_id = traces.trace_id
        AND card_events.pin_present = true
      )
      SQL
    )
  end
end
