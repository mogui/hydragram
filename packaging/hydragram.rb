cask "hydragram" do
  version "0.0.0"
  sha256 "0000000000000000000000000000000000000000000000000000000000000000"

  url "https://github.com/mogui/hydragram/releases/download/v#{version}/Hydragram-#{version}.zip"
  name "Hydragram"
  desc "Editor di diagrammi testuali con anteprima live"
  homepage "https://github.com/mogui/hydragram"

  depends_on macos: ">= :tahoe"

  app "Hydragram.app"
end
