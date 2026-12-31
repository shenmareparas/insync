class InsyncPlayer < Formula
  desc "Watch videos together with synchronized playback in external players"
  homepage "https://github.com/shenmareparas/insync"
  url "https://github.com/shenmareparas/insync.git", revision: "dfdcf88f5507b88cd7bc22ffc69f43b892e37923"
  version "2026.12.29"
  license "Apache-2.0"
  head "https://github.com/shenmareparas/insync.git", branch: "master"

  depends_on "uv" => :build
  depends_on xcode: ["27.0", :build]
  depends_on macos: :tahoe
  depends_on "python@3.13"

  def install
    # Swift's #filePath locates the Python bridge at runtime. Compile in its final location.
    libexec.install "macos", "syncplay", "syncplayClient.py", "requirements.txt", "requirements_gui.txt"
    cd libexec do
      python = Formula["python@3.13"].opt_bin/"python3.13"
      system "uv", "venv", "--python", python, ".venv"
      system "uv", "pip", "install", "--python", ".venv/bin/python",
             "-r", "requirements.txt", "-r", "requirements_gui.txt"
      system "/bin/bash", "macos/build-app.sh"
      mv "build/Syncplay.app", "InSync.app"
    end
    (bin/"insync-player").write <<~SH
      #!/bin/bash
      exec /usr/bin/open "#{opt_prefix}/libexec/InSync.app" "$@"
    SH
  end

  test do
    system "/usr/bin/codesign", "--verify", "--strict", libexec/"InSync.app"
    cd libexec do
      system ".venv/bin/python", "-c", "import syncplay.ui.json_bridge, twisted, PySide6"
    end
  end
end
