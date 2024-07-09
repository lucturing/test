module Types
  module Enum
    class AdminReportsType < Base
      graphql_name 'AdminReportsType'
      description 'Types of reports generatable by admins'

      value 'pmf_survey_csv'
      value Reports::Handlers::ConversationExport::REPORT_NAME
      value Reports::Handlers::QuestionableActivityTxExport::REPORT_NAME
    end
  end
end
