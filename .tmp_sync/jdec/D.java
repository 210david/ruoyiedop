import com.alibaba.druid.filter.config.ConfigTools;
public class D {
  public static void main(String[] args) throws Exception {
    System.out.println(ConfigTools.decrypt(args[0], args[1]));
  }
}
