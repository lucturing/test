user = User.find ID

# Find all prediction feedbacks created by this user
# where the source is a recurring item stream with a
# flow of 'paycheck'. For each prediction feedback,
# unresolve the prediction item and the recurring item
# stream. Ensure that future possible transactions are
# un-archived and/or created for the prediction item.

begin
  PredictionFeedback
    .joins(:prediction_item)
    .where(user: user)
    .where(prediction_items: { source_type: 'RecurringItemStream' })
    .each do |feedback|
      if feedback.prediction_item.source.flow == 'paycheck'
        feedback.prediction_item.update(
          resolved_at: nil,
          resolver: nil,
          resolution: nil
        )
        feedback.prediction_item.source.unarchive!
        feedback.prediction_item.source.run_predictions
      else
        next
      end
    end
end
