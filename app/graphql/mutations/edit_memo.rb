module Mutations
  class EditMemo < BaseMutation
    description 'Delete an IOU Item'

    field :memo, Types::MemoType, null: true
    field :errors, [Types::ErrorType], null: true

    argument :id, ID, required: true
    argument :body, String, required: true

    def resolve(id:, body:)
      return OpenStruct.new(memo: nil, errors: []) unless current_user

      memo = current_user.memos.find_by(id: id)

      return OpenStruct.new(memo: nil, errors: []) unless memo

      memo.body = body

      if memo.save
        OpenStruct.new(memo: memo, errors: [])
      else
        OpenStruct.new(memo: memo, errors: model_errors(memo))
      end
    end
  end
end
