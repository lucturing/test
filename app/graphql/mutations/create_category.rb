module Mutations
  class CreateCategory < BaseMutation
    description 'Creates an category'

    argument :name, String, required: true
    argument :grouping, String, required: true
    argument :relationship_id, ID, required: false
    argument :team_id, ID, required: false

    field :category, Types::CategoryType, null: true
    field :errors, [Types::ErrorType], null: true

    attr_reader :team_id, :relationship_id

    def resolve(name:, grouping:, relationship_id: nil, team_id: nil)
      @relationship_id = relationship_id
      @team_id = team_id

      unless current_user
        return(
          OpenStruct.new(
            category: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      { name: name, grouping: grouping }.map do |attr, val|
        unless val.present?
          return(
            OpenStruct.new(
              category: nil,
              errors: [error_response(attr, 'must be present')]
            )
          )
        end
      end

      unless grouping.downcase.in?(Category::GROUPINGS)
        return(
          OpenStruct.new(
            category: nil,
            errors: [
              error_response(
                'grouping',
                "must be one of #{Category::GROUPINGS.join(', ')}"
              )
            ]
          )
        )
      end

      unless team.present?
        return(
          OpenStruct.new(
            category: nil,
            errors: [error_response('team', 'could not be found')]
          )
        )
      end

      clean_name =
        name.include?('#') ? Hashtag.from_hashtag(name) : name.downcase
      pre_existing = Category.find_by(name: clean_name, team: team)

      if pre_existing
        return(
          OpenStruct.new(
            category: pre_existing,
            errors: [
              error_response('name', "already exists in #{grouping.capitalize}")
            ]
          )
        )
      end

      category =
        Category.create(
          name: clean_name,
          grouping: grouping.downcase,
          custom: true
        )

      if category.persisted?
        OpenStruct.new(category: category, errors: [])
      else
        OpenStruct.new(category: nil, errors: model_errors(category))
      end
    end

    def team
      if team_id.present?
        current_user.teams.active.with_open_accounts.find_by(id: team_id)
      elsif relationship_id.present?
        current_user.teams.active.with_open_accounts.first
      end
    end
  end
end
