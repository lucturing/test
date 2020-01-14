module Mutations
  class CreateMemo < BaseMutation
    description 'Creates a memo'

    field :memo, Types::MemoType, null: true
    field :errors, [Types::ErrorType], null: true

    argument :source_id, ID, required: true
    argument :source_type, String, required: true
    argument :body, String, required: true

    def resolve(source_id:, source_type:, body:)
      return OpenStruct.new(memo: nil, errors: []) unless current_user

      source = source_type.constantize.find_by(id: source_id)
      return OpenStruct.new(memo: nil, errors: []) unless source

      memo = Memo.create(
        source: source,
        body: body,
        creator: current_user
      )

      if memo.persisted?
        OpenStruct.new(memo: memo, errors: [])
      else
        OpenStruct.new(memo: memo, errors: model_errors(memo))
      end
    end
  end
end
