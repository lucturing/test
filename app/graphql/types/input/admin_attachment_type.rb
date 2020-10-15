module Types
  module Input
    class AdminAttachmentType < Types::BaseInputObject
      argument :name,
               String,
               required: true, description: 'The name of the file'
      argument :body,
               String,
               required: true, description: 'The text body of the file'
    end
  end
end
