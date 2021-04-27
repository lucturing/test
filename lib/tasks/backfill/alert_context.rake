namespace :backfill do
  desc 'Backfills alert CTAs and context based on a type mapping'
  task alert_context: :environment do
    actionable_alerts = Alerts::Todo::TODO_CTAS.keys
    matching_alerts = Alert.where(event: actionable_alerts)
    puts "Updating #{matching_alerts.count} alerts..."
    matching_alerts.update_all(context: 'actionable')
    puts 'Done!'
  end
end
