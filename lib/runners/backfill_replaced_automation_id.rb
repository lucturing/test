report = CSV.generate(headers: true) do |csv|
  csv << %w[log_id old_automation_id replacement_automation_id]

  SystemLog.where(event: 'automation.create_replacement').find_each do |log|
    new_automation = log.source
    old_automation_id = log.data.fetch('old_automation_id')
    new_automation&.update(
      replaced_automation_id: old_automation_id
    )
    csv << [log&.id, old_automation_id, new_automation&.id]
  end
end
puts report
