module Predictive
  class FeedbackResponder
    attr_reader :feedback, :response

    def initialize(feedback:)
      @feedback = feedback
      @response = OpenStruct.new(feedback.response)
    end

    def process
      if response.should_archive && response.frequency == nil
        feedback.prediction_item.resolve(
          resolver: response.user,
          resolution: 'flagged do not predict'
        )
      end
    end
  end
end
