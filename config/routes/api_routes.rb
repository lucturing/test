module ApiRoutes
  def self.extended(router)
    router.instance_exec do
      post "/graphql", to: "graphql#execute"
      mount ActionCable.server, at: "/cable"
    end
  end
end
