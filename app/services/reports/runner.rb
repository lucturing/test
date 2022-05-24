module Reports
  class Runner
    attr_reader :report

    def initialize(report:)
      @report = report
    end

    def process
      report.handler.process
      if report.processed_at.present? && report.notify_requester &&
           report.notifier
        report.notifier.deliver
      end
    end
  end
end
