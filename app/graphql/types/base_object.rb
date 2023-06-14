class Types::BaseObject < GraphQL::Schema::Object
  def current_user
    context[:current_user]
  end

  def current_admin
    context[:current_admin]
  end

  def current_app_version
    context[:app_version]
  end
end
