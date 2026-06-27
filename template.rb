require 'fileutils'
# Setup vite as asset bundler

use_vue     = false
use_devise  = false

gem "vite_rails"

gsub_file 'app/views/layouts/application.html.erb', /<%= stylesheet_link_tag :app %>/, ''
gsub_file 'app/views/layouts/application.html.erb', /<%= javascript_importmap_tags %>/, ''

environment 'config.action_view.preload_links_header = false', env: :development
copy_file File.join(File.dirname(__FILE__), "vite.json"), "config/vite.json"
copy_file File.join(File.dirname(__FILE__), "dev-binary"), "bin/dev", {force: true}  


empty_directory "app/frontend"

file "app/frontend/entrypoints/application.css", <<-CODE
  @import "tailwindcss";
  @source "../../views/**/*.erb";
  @source "../../helpers/**/*.rb";
  @source "../../app/views/**/*.html.erb";
  @source "../../app/views/**/*.html+*.erb";
  @source "../../app/views/**/*.rb";
  @source "../../app/helpers/**/*.rb";
  @source "../../app/frontend/**/*.js";
  @source "../../app/javascript/**/*.js";
CODE

after_bundle do 
  run "yarn init -y"
  
  run "yarn add -D tailwindcss @tailwindcss/vite vite-plugin-rails rollup"

  run "bundle exec vite install"
  remove_file "config/vite.json"
  copy_file File.join(File.dirname(__FILE__), "vite.json"), "config/vite.json"
  copy_file File.join(destination_root, "app/javascript/entrypoints/application.js"), "app/frontend/entrypoints/application.js"    
  FileUtils.rm_rf("app/javascript/entrypoints")
  insert_into_file "app/views/layouts/application.html.erb", "<%= vite_stylesheet_tag 'application' %>", after: "<%= vite_javascript_tag 'application' %>"

  generate(:controller, "homes")
  route "root to: 'homes#index'"

  inject_into_class "app/controllers/homes_controller.rb", "HomesController" do 
    "def index; end\n"
  end

  if yes?("Use vue?")
    use_vue = true
    run "yarn add vue @vitejs/plugin-vue"
    prepend_to_file "app/frontend/entrypoints/application.js", "import App from './../test_app.vue'\n"
    prepend_to_file "app/frontend/entrypoints/application.js", "import { createApp } from 'vue'\n"

    append_to_file "app/frontend/entrypoints/application.js", <<-CODE2
      document.addEventListener('DOMContentLoaded', () => {
        var appContainer = document.getElementById("vue-app")
        if(appContainer){
          createApp(App).mount('#vue-app')
        }
      })      
    CODE2

    file "app/frontend/test_app.vue", <<-CODE
      <script>
        export default {
          data: function(){
            return {
              counter: 0
            }
          }
        }
      </script>

      <template>
        <p>Counter is: {{counter}}</p>
        <button @click='counter += 1'>Click me!</button>
      </template>
    CODE
  end

  create_file "app/views/homes/index.html.erb", ''
  insert_into_file "app/views/homes/index.html.erb" do 
    '<div class="text-blue-200">go go go</div>'
  end

  insert_into_file "app/views/homes/index.html.erb" do 
    '<div id="vue-app"></div>'
  end if use_vue


  copy_file File.join(File.dirname(__FILE__), "vite.config.mts"), "vite.config.mts", {force: true} 

end

# if yes?("Use devise?")
#   gem "devise"
#   devise_model = ask("What would you like the user model to be called?", default: "User")
# end

