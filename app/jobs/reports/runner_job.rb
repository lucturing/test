module Reports
  class RunnerJob < ActiveJob::Base
    queue_as :low

    def perform(id:)
      report = Report.find_by(id: id)
      raise SafeJobRetryError.new unless report
      Runner.new(report: report).process
    end
  end
end
