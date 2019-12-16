module ApiRoutes
  def self.extended(router)
    router.instance_exec do
      post "/graphql", to: "graphql#execute"
    end
  end
end
