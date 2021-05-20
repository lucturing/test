module Resolvers
  class ProductTriggers < BaseResolver
    argument :app_version, String, required: true

    type Types::ProductTriggersType, null: false

    def resolve(app_version:)
      unless current_user.present?
        return(
          OpenStruct.new(
            show_pmf_survey: false,
            content_updates: [],
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      @app_version = app_version
      OpenStruct.new(
        show_pmf_survey: show_pmf_survey?,
        content_updates: content_updates,
        errors: []
      )
    end

    private

    attr_reader :app_version

    def content_updates
      @content_updates ||=
        Resolvers::ContentUpdates.new(
          object: nil, field: nil, context: { current_user: current_user }
        ).resolve(app_version: app_version)
    end

    def show_pmf_survey?
      Surveys::ProductMarketFit.new(user: current_user).show_survey? &&
        content_updates.blank?
    end
  end
end
