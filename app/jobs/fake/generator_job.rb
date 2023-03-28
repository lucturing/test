module Fake
  class GeneratorJob < ActiveJob::Base
    queue_as :urgent

    def perform(id:)
      job = FakeGenerator.find(id)
      job.process
    end
  end
end
