module Predictive
  class FeedbackResponder
    attr_reader :feedback, :response

    def initialize(feedback:)
      @feedback = feedback
      @response = OpenStruct.new(feedback.response)
    end

    def process
      if response.should_archive
        feedback.prediction_item.resolve(
          resolver: response.user,
          resolution: 'flagged as incorrect'
        )
      end
    end
  end
end
