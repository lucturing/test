def migrate(automation)
  ris = automation.source
  paycheck_stream = PaycheckStream.joins(:trans).find_by(
    trans: { recurring_item_stream_id: ris.id }
  )
  if paycheck_stream.present?
    automation.update(source: paycheck_stream)
    ris.archive!
  else
    puts "No paycheck stream found for automation #{automation.id}"
  end
end
