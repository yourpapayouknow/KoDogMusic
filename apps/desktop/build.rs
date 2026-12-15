/// 编译原生界面与 Windows 可执行文件图标。
fn main() {
    println!("cargo:rerun-if-changed=app.rc");
    println!("cargo:rerun-if-changed=../../assets/icon.ico");
    embed_resource::compile("app.rc", embed_resource::NONE)
        .manifest_required()
        .expect("Windows application icon compilation");
    slint_build::compile("ui/app-window.slint").expect("Slint UI compilation");
}
