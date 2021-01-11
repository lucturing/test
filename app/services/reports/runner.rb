module Reports
  class Runner
    attr_reader :report

    def initialize(report:)
      @report = report
    end

    def process
      handler.process
    end

    def handler
      case report.name
      when 'user_index_csv'
        Reports::Handlers::UserIndexCsv.new(report: report)
      end
    end
  end
end
