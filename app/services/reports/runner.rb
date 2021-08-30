module Reports
  class Runner
    attr_reader :report

    def initialize(report:)
      @report = report
    end

    def process
      handler.process
      if report.processed_at.present?
        AdminReportMailer.user_csv_report(report: report).deliver
      end
    end

    def handler
      case report.name
      when 'pmf_survey_csv'
        Reports::Handlers::PmfSurveyCsv.new(report: report)
      when 'user_index_csv'
        Reports::Handlers::UserIndexCsv.new(report: report)
      when 'topline_health_check_csv'
        Reports::Handlers::ToplineHealthCheckCsv.new(report: report)
      when 'fees_csv'
        Reports::Handlers::FeesCsv.new(report: report)
      when 'fraud_research'
        Reports::Handlers::FraudResearch.new(report: report)
      end
    end
  end
end
